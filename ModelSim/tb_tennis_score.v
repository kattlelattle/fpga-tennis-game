`timescale 1ns/1ps

// testbench for the scoring, deuce, advantage, sets, tiebreak, server and match over
module tb_tennis_score;

reg clk = 0;
reg reset = 1;
reg point_p = 0;
reg point_o = 0;
wire [3:0] pts_p, pts_o, games_p, games_o;
wire [1:0] sets_p, sets_o;
wire tiebreak, server_p, gwp, gwo, swp, swo, match_over, match_winner_p, deuce, adv_p, adv_o;

tennis_score dut (
    .clk(clk),
    .reset(reset),
    .point_p(point_p),
    .point_o(point_o),
    .pts_p(pts_p),
    .pts_o(pts_o),
    .games_p(games_p),
    .games_o(games_o),
    .sets_p(sets_p),
    .sets_o(sets_o),
    .tiebreak(tiebreak),
    .server_p(server_p),
    .game_won_p(gwp),
    .game_won_o(gwo),
    .set_won_p(swp),
    .set_won_o(swo),
    .match_over(match_over),
    .match_winner_p(match_winner_p),
    .deuce(deuce),
    .adv_p(adv_p),
    .adv_o(adv_o)
);

always #10 clk = ~clk;

integer errors = 0;
integer i;

// player or opponent wins one point
task pt_p;
    begin
        @(negedge clk);
        point_p = 1;
        @(negedge clk);
        point_p = 0;
        @(negedge clk);
    end
endtask

task pt_o;
    begin
        @(negedge clk);
        point_o = 1;
        @(negedge clk);
        point_o = 0;
        @(negedge clk);
    end
endtask

// a whole love game
task game_p;
    begin
        pt_p; pt_p; pt_p; pt_p;
    end
endtask

task game_o;
    begin
        pt_o; pt_o; pt_o; pt_o;
    end
endtask

task do_reset;
    begin
        @(negedge clk);
        reset = 1;
        repeat (3) @(negedge clk);
        reset = 0;
        @(negedge clk);
    end
endtask

// checks points, games and sets
task check(input [3:0] pp, po, gp, go, input [1:0] sp, so, input [255:0] name);
    begin
        if (pts_p === pp && pts_o === po && games_p === gp && games_o === go && sets_p === sp && sets_o === so)
            $display("ok %0s   pts %0d-%0d games %0d-%0d sets %0d-%0d", name, pts_p, pts_o, games_p, games_o, sets_p, sets_o);
        else begin
            errors = errors + 1;
            $display("FAIL %0s: got pts %0d-%0d games %0d-%0d sets %0d-%0d, wanted pts %0d-%0d games %0d-%0d sets %0d-%0d", name, pts_p, pts_o, games_p, games_o, sets_p, sets_o, pp, po, gp, go, sp, so);
        end
    end
endtask

// checks a single signal
task flag(input got, input exp, input [255:0] name);
    begin
        if (got === exp)
            $display("ok %0s = %0d", name, got);
        else begin
            errors = errors + 1;
            $display("FAIL %0s: got %0d wanted %0d", name, got, exp);
        end
    end
endtask

initial begin
    repeat (3) @(negedge clk);
    reset = 0;
    @(negedge clk);

    // normal games
    check(0,0, 0,0, 0,0, "after reset");
    flag(server_p, 1, "player serves first");
    pt_p; check(1,0, 0,0, 0,0, "15-0");
    pt_p; check(2,0, 0,0, 0,0, "30-0");
    pt_p; check(3,0, 0,0, 0,0, "40-0");
    pt_p; check(0,0, 1,0, 0,0, "player wins the game");
    flag(server_p, 0, "server changes after a game");
    game_o; check(0,0, 1,1, 0,0, "opponent wins a game");
    flag(server_p, 1, "server changes back");

    // deuce and advantage
    do_reset;
    pt_p; pt_p; pt_p; pt_o; pt_o;
    check(3,2, 0,0, 0,0, "40-30");
    flag(deuce, 0, "not deuce at 40-30");
    pt_o; check(3,3, 0,0, 0,0, "40-40");
    flag(deuce, 1, "deuce at 40-40");
    pt_p; check(4,3, 0,0, 0,0, "advantage player");
    flag(adv_p, 1, "adv_p");
    pt_o; check(3,3, 0,0, 0,0, "back to deuce");
    pt_o; check(3,4, 0,0, 0,0, "advantage opponent");
    flag(adv_o, 1, "adv_o");
    pt_p; check(3,3, 0,0, 0,0, "deuce again");
    for (i = 0; i < 5; i = i + 1) begin
        pt_p;
        pt_o;
    end
    check(3,3, 0,0, 0,0, "still deuce after 5 more rounds");
    pt_o; pt_o;
    check(0,0, 0,1, 0,0, "opponent wins game from advantage");

    // sets
    do_reset;
    for (i = 0; i < 5; i = i + 1) game_p;
    check(0,0, 5,0, 0,0, "5-0 in games");
    game_p;
    check(0,0, 0,0, 1,0, "6-0 player wins the set");

    do_reset;
    for (i = 0; i < 4; i = i + 1) begin
        game_p;
        game_o;
    end
    game_p; check(0,0, 5,4, 0,0, "5-4");
    game_p; check(0,0, 0,0, 1,0, "6-4 player wins the set");

    do_reset;
    for (i = 0; i < 5; i = i + 1) begin
        game_p;
        game_o;
    end
    game_p; check(0,0, 6,5, 0,0, "6-5 no set yet");
    flag(tiebreak, 0, "no tiebreak at 6-5");
    game_p; check(0,0, 0,0, 1,0, "7-5 player wins the set");

    // tiebreak
    do_reset;
    for (i = 0; i < 5; i = i + 1) begin
        game_p;
        game_o;
    end
    game_p;
    game_o;
    check(0,0, 6,6, 0,0, "6-6 in games");
    flag(tiebreak, 1, "tiebreak starts");
    flag(server_p, 1, "player serves first point of the tiebreak");
    pt_p; flag(server_p, 0, "server changes after point 1");
    pt_p; flag(server_p, 0, "same server for point 3");
    pt_p; flag(server_p, 1, "server changes after point 3");
    check(3,0, 6,6, 0,0, "tiebreak 3-0 shows the real count");
    flag(deuce, 0, "no deuce flag in a tiebreak");
    pt_p; pt_p; pt_p;
    check(6,0, 6,6, 0,0, "tiebreak 6-0");
    pt_p;
    check(0,0, 0,0, 1,0, "tiebreak 7-0 player wins the set");
    flag(tiebreak, 0, "tiebreak cleared");
    flag(server_p, 0, "first receiver of the tiebreak serves next");

    // tiebreak that goes past 7, need to win by 2
    do_reset;
    for (i = 0; i < 5; i = i + 1) begin
        game_p;
        game_o;
    end
    game_p;
    game_o;
    for (i = 0; i < 6; i = i + 1) begin
        pt_p;
        pt_o;
    end
    check(6,6, 6,6, 0,0, "tiebreak 6-6");
    pt_p; check(7,6, 6,6, 0,0, "tiebreak 7-6 not over");
    pt_o; check(7,7, 6,6, 0,0, "tiebreak 7-7 shows the real count");
    pt_o; check(7,8, 6,6, 0,0, "tiebreak 7-8");
    pt_o; check(0,0, 0,0, 0,1, "tiebreak 7-9 opponent wins the set");

    // match
    do_reset;
    for (i = 0; i < 6; i = i + 1) game_p;
    check(0,0, 0,0, 1,0, "player wins set 1");
    flag(match_over, 0, "match not over after 1 set");
    for (i = 0; i < 6; i = i + 1) game_o;
    check(0,0, 0,0, 1,1, "opponent wins set 2");
    for (i = 0; i < 6; i = i + 1) game_p;
    check(0,0, 0,0, 2,1, "player wins set 3");
    flag(match_over, 1, "match over");
    flag(match_winner_p, 1, "player won");
    pt_o; pt_o; pt_o; pt_o;
    check(0,0, 0,0, 2,1, "points ignored after the match");

    do_reset;
    check(0,0, 0,0, 0,0, "reset clears everything");
    flag(match_over, 0, "match_over cleared");

    if (errors == 0)
        $display("tb_tennis_score: PASS");
    else
        $display("tb_tennis_score: FAIL (%0d errors)", errors);
    $stop;
end

endmodule
