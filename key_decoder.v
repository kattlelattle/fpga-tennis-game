`timescale 1ns/1ps

// turns keyboard scan codes into one cycle pulses
// space = swing, enter = start, p = pause/resume, esc = stop
module key_decoder (
    input clk,
    input reset,
    input [7:0] data,
    input valid,
    output reg swing,
    output reg start,
    output reg pause_toggle,
    output reg stop
);

// scan codes (set 2)
parameter SC_SPACE = 8'h29;
parameter SC_ENTER = 8'h5A;
parameter SC_P = 8'h4D;
parameter SC_ESC = 8'h76;

reg brk; // last byte was f0, so the next key is being released
reg ext; // last byte was e0, extended key (ignored)
reg [3:0] held; // which keys are down: esc, p, enter, space

// which of our keys this byte is
wire [3:0] sel = (data == SC_SPACE) ? 4'b0001 :
                 (data == SC_ENTER) ? 4'b0010 :
                 (data == SC_P) ? 4'b0100 :
                 (data == SC_ESC) ? 4'b1000 : 4'b0000;

always @(posedge clk) begin
    swing <= 1'b0;
    start <= 1'b0;
    pause_toggle <= 1'b0;
    stop <= 1'b0;
    if (reset) begin
        brk <= 1'b0;
        ext <= 1'b0;
        held <= 4'b0000;
    end
    else if (valid) begin
        if (data == 8'hE0)
            ext <= 1'b1;
        else if (data == 8'hF0)
            brk <= 1'b1;
        else begin
            brk <= 1'b0;
            ext <= 1'b0;
            if (!ext) begin
                if (brk)
                    held <= held & ~sel; // key released
                else begin
                    held <= held | sel;
                    // only pulse on the first press, holding the key repeats the code
                    swing <= sel[0] & ~held[0];
                    start <= sel[1] & ~held[1];
                    pause_toggle <= sel[2] & ~held[2];
                    stop <= sel[3] & ~held[3];
                end
            end
        end
    end
end

endmodule
