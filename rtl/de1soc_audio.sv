// Board audio output. Codec supplies BCLK and LRCK (master mode).
module de1soc_audio(
    input logic clk50, reset, hit_snd, miss_snd, point_snd, bounce_snd, cheer_snd, cheer_big_snd, boo_snd, voice_go,
    input logic [23:0] voice_seq,
    input wire AUD_BCLK, AUD_DACLRCK,
    output wire AUD_XCK,
    output logic AUD_DACDAT,
    inout wire FPGA_I2C_SCLK, FPGA_I2C_SDAT,
    output wire ready, failed
);
    wire pll_locked;
    wire config_reset;
    logic [1:0] lock_sync;
    audio_pll_12m pll(.clk50(clk50),.reset(reset),.clk12(AUD_XCK),.locked(pll_locked));
    always_ff @(posedge clk50) begin
        if (reset) lock_sync<=0;
        else lock_sync<={lock_sync[0],pll_locked};
    end
    assign config_reset=reset || !lock_sync[1];
    wm8731_init init(.clk(clk50),.reset(config_reset),
        .scl(FPGA_I2C_SCLK),.sda(FPGA_I2C_SDAT),.ready(ready),.failed(failed));
    // Toggle each sparse event, then synchronize into BCLK domain.
    logic hit_toggle, miss_toggle, point_toggle, bounce_toggle, cheer_toggle, big_toggle, boo_toggle, voice_toggle;
    always_ff @(posedge clk50) begin
        if (config_reset) begin hit_toggle<=0; miss_toggle<=0; point_toggle<=0; bounce_toggle<=0; cheer_toggle<=0; big_toggle<=0; boo_toggle<=0; voice_toggle<=0; end
        else begin
            if (hit_snd && ready) hit_toggle<=!hit_toggle;
            if (miss_snd && ready) miss_toggle<=!miss_toggle;
            if (point_snd && ready) point_toggle<=!point_toggle;
            if (bounce_snd && ready) bounce_toggle<=!bounce_toggle;
            if (cheer_snd && ready) cheer_toggle<=!cheer_toggle;
            if (cheer_big_snd && ready) big_toggle<=!big_toggle;
            if (boo_snd && ready) boo_toggle<=!boo_toggle;
            if (voice_go && ready) voice_toggle<=!voice_toggle; // voice_seq is already stable when this flips
        end
    end
    logic [1:0] reset_release, hit_sync, miss_sync, point_sync, bounce_sync, cheer_sync, big_sync, boo_sync, voice_sync;
    logic hit_seen, miss_seen, point_seen, bounce_seen, cheer_seen, big_seen, boo_seen, voice_seen;
    wire reset_audio;
    always_ff @(posedge AUD_BCLK or posedge config_reset) begin
        if (config_reset) reset_release<=0;
        else reset_release<={reset_release[0],1'b1};
    end
    assign reset_audio=!reset_release[1];
    logic lr_previous;
    wire sample_tick;
    logic signed [15:0] pcm;
    assign sample_tick=lr_previous && !AUD_DACLRCK;
    always_ff @(posedge AUD_BCLK or posedge reset_audio) begin
        if (reset_audio) begin
            hit_sync<=0; miss_sync<=0; point_sync<=0; hit_seen<=0; miss_seen<=0; point_seen<=0; lr_previous<=1;
            bounce_sync<=0; cheer_sync<=0; bounce_seen<=0; cheer_seen<=0;
            big_sync<=0; boo_sync<=0; big_seen<=0; boo_seen<=0; voice_sync<=0; voice_seen<=0;
        end else begin
            hit_sync<={hit_sync[0],hit_toggle};
            point_sync<={point_sync[0],point_toggle};
            miss_sync<={miss_sync[0],miss_toggle};
            hit_seen<=hit_sync[1]; miss_seen<=miss_sync[1]; point_seen<=point_sync[1];
            bounce_sync<={bounce_sync[0],bounce_toggle}; cheer_sync<={cheer_sync[0],cheer_toggle};
            bounce_seen<=bounce_sync[1]; cheer_seen<=cheer_sync[1];
            big_sync<={big_sync[0],big_toggle}; boo_sync<={boo_sync[0],boo_toggle};
            big_seen<=big_sync[1]; boo_seen<=boo_sync[1];
            voice_sync<={voice_sync[0],voice_toggle}; voice_seen<=voice_sync[1];
            lr_previous<=AUD_DACLRCK;
        end
    end
    tennis_sound sound(.clk(AUD_BCLK),.reset(reset_audio),.sample_tick(sample_tick),
        .hit_snd(hit_sync[1] ^ hit_seen),.miss_snd(miss_sync[1] ^ miss_seen),
        .point_snd(point_sync[1] ^ point_seen),
        .bounce_snd(bounce_sync[1] ^ bounce_seen),.cheer_snd(cheer_sync[1] ^ cheer_seen),
        .cheer_big_snd(big_sync[1] ^ big_seen),.boo_snd(boo_sync[1] ^ boo_seen),
        .voice_go(voice_sync[1] ^ voice_seen),.voice_seq(voice_seq),
        .sample(pcm));
    // Sample LRCK on a rising edge, send MSB on the following falling edge.
    // I2S has one dummy bit after each LRCK transition. Pad to the channel slot.
    logic lr_sent;
    logic [15:0] shift_data;
    logic [4:0] bits_left;
    logic signed [15:0] stereo_sample;
    always_ff @(negedge AUD_BCLK or posedge reset_audio) begin
        if (reset_audio) begin
            lr_sent<=1; shift_data<=0; bits_left<=0;
            AUD_DACDAT<=0; stereo_sample<=0;
        end else if (lr_previous != lr_sent) begin
            lr_sent<=lr_previous;
            bits_left<=15;
            if (!lr_previous) begin
                stereo_sample<=pcm;
                AUD_DACDAT<=pcm[15];
                shift_data<={pcm[14:0],1'b0};
            end else begin
                AUD_DACDAT<=stereo_sample[15];
                shift_data<={stereo_sample[14:0],1'b0};
            end
        end else if (bits_left!=0) begin
            AUD_DACDAT<=shift_data[15];
            shift_data<={shift_data[14:0],1'b0};
            bits_left<=bits_left-1'b1;
        end else AUD_DACDAT<=0;
    end
endmodule
