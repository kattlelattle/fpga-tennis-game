// WM8731 single-master write: address byte 0x34 + register/data word.
// 100 kHz nominal; open-drain SCL/SDA. No other master may own this bus.
module codec_i2c_write #(
    parameter integer QUARTER_CYCLES=125
)(
    input logic clk, reset, start,
    input logic [15:0] register_word,
    inout wire scl, sda,
    output logic busy, done, error
);
    logic scl_low, sda_low;
    logic [4:0] state, bit_index;
    logic [23:0] payload;
    logic [31:0] divider;
    logic nack;
    logic [1:0] sda_sync;
    assign scl = scl_low ? 1'b0 : 1'bz;
    assign sda = sda_low ? 1'b0 : 1'bz;
    always_ff @(posedge clk) begin
        if (reset) begin
            state<=0; bit_index<=23; payload<=0; divider<=0;
            busy<=0; done<=0; error<=0; nack<=0;
            scl_low<=0; sda_low<=0; sda_sync<=2'b11;
        end else begin
            sda_sync <= {sda_sync[0],sda};
            done<=0;
            if (!busy) begin
                divider<=0; scl_low<=0; sda_low<=0;
                if (start) begin
                    payload<={8'h34,register_word};
                    bit_index<=23; state<=1; busy<=1; error<=0; nack<=0;
                end
            end else if (divider == QUARTER_CYCLES-1) begin
                divider<=0;
                if (state==1) begin scl_low<=0; sda_low<=0; state<=2; end
                else if (state==2) begin scl_low<=0; sda_low<=1; state<=3; end
                else if (state==3) begin
                    scl_low<=1; sda_low<=!payload[bit_index]; state<=4;
                end else if (state==4) begin scl_low<=0; state<=5; end
                else if (state==5) state<=6;
                else if (state==6) begin
                    scl_low<=1;
                    if (bit_index==16 || bit_index==8 || bit_index==0) state<=7;
                    else begin bit_index<=bit_index-1'b1; state<=3; end
                end else if (state==7) begin scl_low<=1; sda_low<=0; state<=8; end
                else if (state==8) begin scl_low<=0; state<=9; end
                else if (state==9) begin
                    if (sda_sync[1]) nack<=1;
                    state<=10;
                end else if (state==10) begin
                    scl_low<=1;
                    if (bit_index==0 || nack) state<=11;
                    else begin bit_index<=bit_index-1'b1; state<=3; end
                end else if (state==11) begin scl_low<=1; sda_low<=1; state<=12; end
                else if (state==12) begin scl_low<=0; state<=13; end
                else if (state==13) begin sda_low<=0; state<=14; end
                else begin busy<=0; done<=1; error<=nack; state<=0; end
            end else divider<=divider+1'b1;
        end
    end
endmodule
