`timescale 1ns/1ps

// tennis scoring
// point_p / point_o are one cycle pulses when the player / opponent wins a point
// pts are raw counts, 0 1 2 3 = 0 15 30 40, 4 = advantage (only happens at 4-3)
// in a tiebreak pts is just the real point count
// game is first to 4 win by 2, set is first to 6 games win by 2, tiebreak at 6-6 first to 7 win by 2
// server_p = 1 means the player serves, player serves first
module tennis_score #(
    parameter SETS_TO_WIN = 2
)(
    input clk,
    input reset,
    input point_p,
    input point_o,
    output reg [3:0] pts_p,
    output reg [3:0] pts_o,
    output reg [3:0] games_p,
    output reg [3:0] games_o,
    output reg [1:0] sets_p,
    output reg [1:0] sets_o,
    output reg tiebreak,
    output reg server_p,
    output reg game_won_p,
    output reg game_won_o,
    output reg set_won_p,
    output reg set_won_o,
    output reg match_over,
    output reg match_winner_p,
    output deuce,
    output adv_p,
    output adv_o
);

assign deuce = ~tiebreak & (pts_p >= 3) & (pts_p == pts_o);
assign adv_p = ~tiebreak & (pts_p >= 4) & (pts_p == pts_o + 1);
assign adv_o = ~tiebreak & (pts_o >= 4) & (pts_o == pts_p + 1);

// temp values used inside the always block
reg [3:0] np, no, ngp, ngo;
reg gw_p, gw_o, set_end;
reg tb_first; // who served the first point of the tiebreak

always @(posedge clk) begin
    game_won_p <= 1'b0;
    game_won_o <= 1'b0;
    set_won_p <= 1'b0;
    set_won_o <= 1'b0;
    if (reset) begin
        pts_p <= 4'd0;
        pts_o <= 4'd0;
        games_p <= 4'd0;
        games_o <= 4'd0;
        sets_p <= 2'd0;
        sets_o <= 2'd0;
        tiebreak <= 1'b0;
        server_p <= 1'b1;
        tb_first <= 1'b1;
        match_over <= 1'b0;
        match_winner_p <= 1'b0;
    end
    // only do something when exactly one point pulse comes in
    else if (!match_over && (point_p ^ point_o)) begin
        np = pts_p + point_p;
        no = pts_o + point_o;

        // did this point win the game
        if (tiebreak) begin
            gw_p = (np >= 7) && (np >= no + 2);
            gw_o = (no >= 7) && (no >= np + 2);
        end
        else begin
            gw_p = (np >= 4) && (np >= no + 2);
            gw_o = (no >= 4) && (no >= np + 2);
        end

        if (!(gw_p | gw_o)) begin
            // game still going, store deuce as 3-3 and tiebreak level as 6-6 so the counters dont keep growing
            if (!tiebreak && np >= 3 && np == no) begin
                np = 4'd3;
                no = 4'd3;
            end
            //tiebreak keeps the real count so the display is right (7-7, 8-8 ...)
            //only a tie at 14-14 is moved back to 12-12 so the 4 bit counters can't overflow
            if (tiebreak && np >= 14 && np == no) begin
                np = 4'd12;
                no = 4'd12;
            end
            pts_p <= np;
            pts_o <= no;
            // tiebreak server changes after point 1 and then every 2 points
            if (tiebreak && (np[0] ^ no[0]))
                server_p <= ~server_p;
        end
        else begin
            // game over
            pts_p <= 4'd0;
            pts_o <= 4'd0;
            game_won_p <= gw_p;
            game_won_o <= gw_o;
            ngp = games_p + gw_p;
            ngo = games_o + gw_o;

            // winning the tiebreak wins the set, otherwise need 6 games and 2 ahead
            if (tiebreak)
                set_end = 1'b1;
            else
                set_end = (ngp >= 6 && ngp >= ngo + 2) || (ngo >= 6 && ngo >= ngp + 2);

            if (set_end) begin
                games_p <= 4'd0;
                games_o <= 4'd0;
                tiebreak <= 1'b0;
                sets_p <= sets_p + gw_p;
                sets_o <= sets_o + gw_o;
                set_won_p <= gw_p;
                set_won_o <= gw_o;
                // after a tiebreak the one who received first serves next
                if (tiebreak)
                    server_p <= ~tb_first;
                else
                    server_p <= ~server_p;
                if ((gw_p && (sets_p + 1 == SETS_TO_WIN)) || (gw_o && (sets_o + 1 == SETS_TO_WIN))) begin
                    match_over <= 1'b1;
                    match_winner_p <= gw_p;
                end
            end
            else begin
                games_p <= ngp;
                games_o <= ngo;
                server_p <= ~server_p;
                if (ngp == 4'd6 && ngo == 4'd6) begin
                    tiebreak <= 1'b1;
                    tb_first <= ~server_p; // whoever serves next serves first in the tiebreak
                end
            end
        end
    end
end

endmodule
