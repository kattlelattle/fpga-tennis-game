// Right-side player follows ball_y, one pixel per movement tick.
module player_auto (
    input logic clk, reset, move,
    input logic [7:0] ball_y,
    output logic [7:0] player_y
);
    logic [7:0] target_y;
    always_comb begin
        target_y = ball_y;
        if (ball_y < 8'd46) target_y = 8'd46;
        else if (ball_y > 8'd214) target_y = 8'd214;
    end
    always_ff @(posedge clk) begin
        if (reset) player_y <= 8'd130;
        else if (move) begin
            if (player_y < target_y) player_y <= player_y + 8'd1;
            else if (player_y > target_y) player_y <= player_y - 8'd1;
        end
    end
endmodule
