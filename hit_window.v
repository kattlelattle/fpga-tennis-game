`timescale 1ns/1ps

// hit window timer
// start loads the counter with 0 when the ball is coming at the player
// swing before OPEN = miss, swing between OPEN and OPEN+LEN = hit, no swing by OPEN+LEN = miss
// zone says where in the window the swing was (0 early, 1 middle, 2 late)
module hit_window #(
    parameter W = 8,
    parameter OPEN = 60, // ticks until the window opens
    parameter LEN = 24 // how many ticks it stays open, keep it a multiple of 3
)(
    input clk,
    input reset,
    input tick,
    input start,
    input swing,
    output reg active,
    output in_window,
    output reg hit,
    output reg miss,
    output reg [1:0] zone
);

parameter CLOSE = OPEN + LEN;
parameter Z1 = OPEN + LEN/3;
parameter Z2 = OPEN + (2*LEN)/3;

reg [W-1:0] cnt;

// comparators
wire ge_open = (cnt >= OPEN);
wire lt_close = (cnt < CLOSE);
wire lt_z1 = (cnt < Z1);
wire lt_z2 = (cnt < Z2);

assign in_window = active & ge_open & lt_close;

always @(posedge clk) begin
    hit <= 1'b0;
    miss <= 1'b0;
    if (reset) begin
        active <= 1'b0;
        cnt <= 0;
        zone <= 2'd0;
    end
    else if (!active) begin
        // swings are ignored when no ball is coming
        if (start) begin
            active <= 1'b1;
            cnt <= 0;
        end
    end
    else if (swing) begin
        active <= 1'b0;
        if (in_window) begin
            hit <= 1'b1;
            if (lt_z1)
                zone <= 2'd0;
            else if (lt_z2)
                zone <= 2'd1;
            else
                zone <= 2'd2;
        end
        else
            miss <= 1'b1;
    end
    else if (tick) begin
        cnt <= cnt + 1'b1;
        // this tick closes the window with no swing
        if (cnt == CLOSE - 1) begin
            active <= 1'b0;
            miss <= 1'b1;
        end
    end
end

endmodule
