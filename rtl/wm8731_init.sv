// 12 MHz MCLK, USB 48 kHz, master mode, I2S, 16-bit, DAC-only playback.
module wm8731_init #(
    parameter integer CLK_HZ=50000000
)(input logic clk, reset, inout wire scl, sda,
  output logic ready, failed);
    logic start, busy, done, error;
    logic [3:0] index;
    logic [1:0] state;
    logic [31:0] delay_count, wait_cycles;
    logic [15:0] word_to_write;
    always_comb begin
        word_to_write=16'h1e00;
        if (index==0) word_to_write=16'h1e00;       // Reset
        else if (index==1) word_to_write=16'h0c17;  // DAC on, output held off
        else if (index==2) word_to_write=16'h0080;  // Mute line input L
        else if (index==3) word_to_write=16'h0280;  // Mute line input R
        else if (index==4) word_to_write=16'h0460;  // Headphone L, reduced level
        else if (index==5) word_to_write=16'h0660;  // Headphone R, reduced level
        else if (index==6) word_to_write=16'h0812;  // DAC selected, mic muted
        else if (index==7) word_to_write=16'h0a00;  // DAC unmuted
        else if (index==8) word_to_write=16'h0e42;  // Master, I2S, 16-bit
        else if (index==9) word_to_write=16'h1001;  // USB, 12 MHz /250 =48 kHz
        else if (index==10) word_to_write=16'h1201; // Active
        else if (index==11) word_to_write=16'h0c07; // Output powered on
        wait_cycles=CLK_HZ/100;
        if (index==11) wait_cycles=CLK_HZ/10;       // Settle before enabling output
    end
    codec_i2c_write #(.QUARTER_CYCLES(CLK_HZ/400000)) writer(
        .clk(clk),.reset(reset),.start(start),.register_word(word_to_write),
        .scl(scl),.sda(sda),.busy(busy),.done(done),.error(error));
    always_ff @(posedge clk) begin
        if (reset) begin
            ready<=0; failed<=0; index<=0; state<=0; delay_count<=0; start<=0;
        end else begin
            start<=0;
            if (!ready && !failed) begin
                if (state==0) begin
                    if (delay_count==wait_cycles-1) begin
                        delay_count<=0; state<=1;
                    end else delay_count<=delay_count+1'b1;
                end else if (state==1) begin
                    if (!busy) begin start<=1; state<=2; end
                end else if (state==2 && done) begin
                    if (error) failed<=1;
                    else if (index==11) ready<=1;
                    else begin index<=index+1'b1; state<=0; delay_count<=0; end
                end
            end
        end
    end
endmodule
