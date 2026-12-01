`timescale 1ns/1ps

// stand-in for bonnie's lfsr opponent, only so the fsm can be tested before we merge
// when the ball gets to the opponent it pulses opp_hit, or opp_miss if miss_next is 1
// the return direction just goes up, straight, down, up, ...
module opp_stub (
    input clk,
    input reset,
    input ball_at_opp,
    input miss_next, // 1 = opponent misses the next ball (testbench or a switch)
    output reg opp_hit,
    output reg opp_miss,
    output reg [1:0] opp_dir
);

always @(posedge clk) begin
    opp_hit <= 0;
    opp_miss <= 0;
    if (reset) opp_dir <= 2'd1;
    else if (ball_at_opp) begin
        opp_hit <= ~miss_next;
        opp_miss <= miss_next;
        opp_dir <= (opp_dir == 2'd2) ? 2'd0 : opp_dir + 1; //next direction
    end
end

endmodule
