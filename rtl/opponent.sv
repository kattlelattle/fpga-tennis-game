// Pseudorandom opponent, same CLOCK_50 domain as ball/FSM.
// MISS_THRESHOLD/256 is the approximate miss rate (default 26/256, about 1 in 10).
module opponent #(
    parameter integer MISS_THRESHOLD=26,
    parameter logic [15:0] SEED=16'hACE1
)(
    input logic clk, reset, ball_at_opp,
    output logic opp_hit, opp_miss,
    output logic [1:0] opp_dir
);
    logic [15:0] lfsr;
    logic arrival_previous;
    always_ff @(posedge clk) begin
        if (reset) begin
            if (SEED==16'd0) lfsr<=16'h0001;
            else lfsr<=SEED;
            arrival_previous<=0;
            opp_hit<=0; opp_miss<=0; opp_dir<=1;
        end else begin
            if (lfsr==16'd0) lfsr<=16'h0001;
            else lfsr<={lfsr[14:0],lfsr[15]^lfsr[13]^lfsr[12]^lfsr[10]};
            arrival_previous<=ball_at_opp;
            opp_hit<=0; opp_miss<=0;
            if (ball_at_opp && !arrival_previous) begin
                if ({1'b0,lfsr[7:0]} < MISS_THRESHOLD) opp_miss<=1;
                else begin
                    opp_hit<=1;
                    if (lfsr[9:8]==2'd0) opp_dir<=0;
                    else if (lfsr[9:8]==2'd1) opp_dir<=1;
                    else if (lfsr[9:8]==2'd2) opp_dir<=0; // opponent never aims wide, so it rarely hits out
                    else opp_dir<=1;
                end
            end
        end
    end
endmodule
