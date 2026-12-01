// Generate signed PCM at 48 kHz; clk is codec BCLK, sample_tick is once/frame.
// FSM events are independent: hit short high, miss low, point two rising notes, bounce short low pock.
// crowd on top of the tones: cheer_snd = short cheer (point won), cheer_big_snd = long loud cheer (game won),
// boo_snd = boo (game lost): a low falling hum mixed with heavily filtered noise.
module tennis_sound #(
    parameter integer SAMPLE_HZ=48000
)(input logic clk, reset, sample_tick, hit_snd, miss_snd, point_snd, bounce_snd, cheer_snd, cheer_big_snd, boo_snd, voice_go,
  input logic [23:0] voice_seq, // umpire call, see voice_player
  output logic signed [15:0] sample);
    logic [2:0] mode;
    logic hit_pending, miss_pending, point_pending, bounce_pending, wave_high;
    logic signed [15:0] tone;
    logic [31:0] age, tone_count, half_period, duration;
    always_comb begin
        half_period=SAMPLE_HZ/(2*1000); duration=SAMPLE_HZ/25;
        if (mode==2) begin half_period=SAMPLE_HZ/(2*150); duration=SAMPLE_HZ/5; end
        else if (mode==3) begin half_period=SAMPLE_HZ/(2*660); duration=SAMPLE_HZ/10; end
        else if (mode==4) begin half_period=SAMPLE_HZ/(2*880); duration=SAMPLE_HZ/10; end
        else if (mode==5) begin half_period=SAMPLE_HZ/(2*250); duration=SAMPLE_HZ/40; end
    end
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            mode<=0; hit_pending<=0; miss_pending<=0; point_pending<=0; bounce_pending<=0;
            age<=0; tone_count<=0; wave_high<=0; tone<=0;
        end else begin
            if (hit_snd) hit_pending<=1;
            if (point_snd) point_pending<=1;
            if (miss_snd) miss_pending<=1;
            if (bounce_snd) bounce_pending<=1;
            if (sample_tick) begin
                if (point_pending || point_snd) begin
                    mode<=3; age<=0; tone_count<=0; wave_high<=0; tone<=0;
                    point_pending<=0; miss_pending<=0; hit_pending<=0;
                end else if ((miss_pending || miss_snd) && (mode<3 || mode==5)) begin
                    mode<=2; age<=0; tone_count<=0; wave_high<=0; tone<=0;
                    miss_pending<=0; hit_pending<=0;
                end else if ((hit_pending || hit_snd) && (mode<2 || mode==5)) begin
                    mode<=1; age<=0; tone_count<=0; wave_high<=0; tone<=0;
                    hit_pending<=0;
                end else if ((bounce_pending || bounce_snd) && mode==0) begin
                    mode<=5; age<=0; tone_count<=0; wave_high<=0; tone<=0;
                    bounce_pending<=0;
                end else begin
                    // Drop stale hit events while a point sequence is playing.
                    hit_pending<=0; miss_pending<=0; bounce_pending<=0;
                    if (mode==0) begin tone<=0; age<=0; tone_count<=0; wave_high<=0; end
                    else if (age==duration-1) begin
                        age<=0; tone_count<=0; wave_high<=0; tone<=0;
                        if (mode==3) mode<=4;
                        else mode<=0;
                    end else begin
                        age<=age+1'b1;
                        if (wave_high) tone<=16'sd4096;
                        else tone<=-16'sd4096;
                        if (tone_count==half_period-1) begin
                            tone_count<=0; wave_high<=!wave_high;
                        end else tone_count<=tone_count+1'b1;
                    end
                end
            end
        end
    end

    // umpire voice calling the score
    logic signed [15:0] voice;
    voice_player umpire(.clk(clk), .reset(reset), .sample_tick(sample_tick), .go(voice_go), .seq(voice_seq), .voice(voice));

    // crowd cheer: white noise from an LFSR, low pass filtered so it sounds like a crowd, louder then quieter
    logic [15:0] noise_lfsr;
    logic signed [15:0] noise_f, noise_lp, cheer, boo;
    logic [31:0] cheer_age, cheer_len, boo_age, boo_count;
    logic cheer_on, cheer_loud, boo_on, boo_high;
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            noise_lfsr<=16'hACE1; noise_f<=0; noise_lp<=0; cheer<=0; boo<=0; sample<=0;
            cheer_age<=0; cheer_len<=0; cheer_on<=0; cheer_loud<=0;
            boo_age<=0; boo_count<=0; boo_on<=0; boo_high<=0;
        end else if (sample_tick || cheer_snd || cheer_big_snd || boo_snd) begin
            // a game cheer wins over a point cheer, a boo stops any cheer
            if (cheer_big_snd) begin cheer_on<=1; cheer_loud<=1; cheer_age<=0; cheer_len<=SAMPLE_HZ*2; end
            else if (cheer_snd && !(cheer_on && cheer_loud)) begin
                cheer_on<=1; cheer_loud<=0; cheer_age<=0; cheer_len<=SAMPLE_HZ*7/10;
            end
            if (boo_snd) begin boo_on<=1; boo_age<=0; boo_count<=0; cheer_on<=0; end
            if (sample_tick) begin
                noise_lfsr<={noise_lfsr[14:0], noise_lfsr[15]^noise_lfsr[13]^noise_lfsr[12]^noise_lfsr[10]};
                // noise_f moves a quarter of the way to the new random value each sample (crowd hiss),
                // noise_lp a sixteenth (low rumble for the boo)
                noise_f<=noise_f + (($signed({{4{noise_lfsr[11]}},noise_lfsr[11:0]}) - noise_f) >>> 2);
                noise_lp<=noise_lp + (($signed({{4{noise_lfsr[11]}},noise_lfsr[11:0]}) - noise_lp) >>> 4);
                // cheer
                if (cheer_on) begin
                    if (cheer_age>=cheer_len) begin cheer_on<=0; cheer<=0; end
                    else begin
                        cheer_age<=cheer_age+1'b1;
                        if (cheer_loud && cheer_age < SAMPLE_HZ*6/5) cheer<=noise_f <<< 1;
                        else if (cheer_age + SAMPLE_HZ/4 < cheer_len) cheer<=noise_f;
                        else cheer<=noise_f >>> 1; //fade out
                    end
                end else cheer<=0;
                // boo: square wave that falls from about 140 Hz to 100 Hz, plus rumble, 1.5 s
                if (boo_on) begin
                    if (boo_age==SAMPLE_HZ*3/2) begin boo_on<=0; boo<=0; end
                    else begin
                        boo_age<=boo_age+1'b1;
                        if (boo_count >= 32'd171 + (boo_age >> 10)) begin boo_count<=0; boo_high<=!boo_high; end
                        else boo_count<=boo_count+1'b1;
                        if (boo_age + SAMPLE_HZ/4 < SAMPLE_HZ*3/2)
                            boo<=(boo_high ? 16'sd1536 : -16'sd1536) + (noise_lp <<< 1);
                        else boo<=(boo_high ? 16'sd768 : -16'sd768) + noise_lp; //fade out
                    end
                end else boo<=0;
                sample<=tone + cheer + boo + voice;
            end
        end
    end
endmodule
