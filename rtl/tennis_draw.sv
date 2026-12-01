// Landscape layout: yellow on left, blue on right, vertical net.
module tennis_draw (
    input logic [8:0] x, ball_x,
    input logic [7:0] y, ball_y, player_y, player_p_y,
    input logic [1:0] left_phase, right_phase,
    input logic [3:0] pts_p,pts_o,games_p,games_o,
    input logic [1:0] sets_p,sets_o,
    input logic tiebreak,
    input logic point_show, point_winner_p,
    output logic [8:0] colour
);
    logic score_ink;
    tennis_scoreboard scoreboard(.x(x),.y(y),.pts_p(pts_p),.pts_o(pts_o),
        .games_p(games_p),.games_o(games_o),.sets_p(sets_p),.sets_o(sets_o),
        .tiebreak(tiebreak),.ink(score_ink));
    logic [8:0] left_x1, left_x2, right_x1, right_x2;
    logic [7:0] left_y1, left_y2, right_y1, right_y2;
    always_comb begin
        // 0 idle; 1 backswing; 2 forward swing; 3 recovery.
        left_x1=9'd76; left_x2=9'd81;
        left_y1=player_p_y-8'd6; left_y2=player_p_y+8'd6;
        if (left_phase == 2'd1) begin
            left_x1=9'd52; left_x2=9'd57;
            left_y1=player_p_y-8'd12; left_y2=player_p_y-8'd2;
        end else if (left_phase == 2'd2) begin
            left_x1=9'd82; left_x2=9'd89;
            left_y1=player_p_y-8'd4; left_y2=player_p_y+8'd8;
        end else if (left_phase == 2'd3) begin
            left_x1=9'd76; left_x2=9'd81;
            left_y1=player_p_y-8'd10; left_y2=player_p_y+8'd2;
        end
        right_x1=9'd239; right_x2=9'd244;
        right_y1=player_y-8'd6; right_y2=player_y+8'd6;
        if (right_phase == 2'd1) begin
            right_x1=9'd263; right_x2=9'd268;
            right_y1=player_y-8'd12; right_y2=player_y-8'd2;
        end else if (right_phase == 2'd2) begin
            right_x1=9'd231; right_x2=9'd238;
            right_y1=player_y-8'd4; right_y2=player_y+8'd8;
        end else if (right_phase == 2'd3) begin
            right_x1=9'd239; right_x2=9'd244;
            right_y1=player_y-8'd10; right_y2=player_y+8'd2;
        end
        colour = 9'b000_100_010;
        if (y < 8'd25) colour = 9'b000_000_000;
        if (y < 8'd25 && score_ink) colour = 9'b111_111_111;
        // Keep the court outline; turn its centre line horizontal.
        if (((x == 9'd35 || x == 9'd285) && y >= 8'd35 && y <= 8'd225) ||
            ((y == 8'd35 || y == 8'd225) && x >= 9'd35 && x <= 9'd285) ||
            (y == 8'd130 && x >= 9'd35 && x <= 9'd285))
            colour = 9'b111_111_111;
        if (x >= 9'd158 && x <= 9'd162 && y >= 8'd35 && y <= 8'd225)
            colour = 9'b100_100_100;
        // Rotated blue body: 13 wide, 21 high, at x=255.
        if (x >= 9'd249 && x <= 9'd261 &&
            y >= player_y - 8'd10 && y <= player_y + 8'd10)
            colour = 9'b001_011_111;
        // Rackets face the net, so blue racket is on its left.
        if (x >= right_x1 && x <= right_x2 &&
            y >= right_y1 && y <= right_y2)
            colour = 9'b111_111_111;
        // Left player follows ball y, just like the opponent.
        if (x >= 9'd59 && x <= 9'd71 &&
            y >= player_p_y - 8'd10 && y <= player_p_y + 8'd10)
            colour = 9'b111_101_000;
        if (x >= left_x1 && x <= left_x2 && y >= left_y1 && y <= left_y2)
            colour = 9'b111_111_111;
        if (x >= ball_x - 9'd2 && x <= ball_x + 9'd2 &&
            y >= ball_y - 8'd2 && y <= ball_y + 8'd2)
            colour = 9'b111_111_000;
        // point banner: 4 px frame around the court, yellow = player won, blue = opponent won
        if (point_show && y >= 8'd25 &&
            (x < 9'd4 || x > 9'd315 || y < 8'd29 || y > 8'd235))
            colour = point_winner_p ? 9'b111_111_000 : 9'b001_011_111;
    end
endmodule
