`timescale 1ns/1ps

// milestone 2 testbench, hit detection with the fsm and datapath
// game_fsm + hit_window + tennis_score + ball and opponent stand-ins (until bonnie's are merged)
// checks: early / centre / late swing send the ball up / straight / down, a rally keeps going,
// no swing and a too early swing give the opponent the point, opponent miss gives the player the point,
// p freezes the ball and goes back to the same state, esc clears
module tb_game_fsm;

parameter CLOCK_PERIOD = 20;
parameter IDLE = 4'd0, SERVE = 4'd2, TO_OPP = 4'd3, TO_PLAYER = 4'd4, SWING = 4'd5, POINT = 4'd6, PAUSE = 4'd8;

reg clk = 0;
reg reset = 1;
reg start = 0, pause_toggle = 0, stop = 0, swing = 0;
reg miss_next = 0; // makes the opponent miss

always #(CLOCK_PERIOD/2) clk = ~clk;

// tick every 4 clocks so the sim is short, frozen while paused
wire tick_raw, playing, paused, clear;
tick_gen #(.DIV(4)) tg (.clk(clk), .reset(reset), .tick(tick_raw));
wire tick = tick_raw & playing;
wire sys_reset = reset | clear;

wire launch, serve, to_opp, ball_run, hw_start, point_p, point_o;
wire hit_snd, miss_snd, point_snd, game_over, point_show, point_winner_p;
wire [1:0] ball_dir, hw_zone, opp_dir;
wire [3:0] state;
wire ball_at_player, ball_at_opp, opp_hit, opp_miss, hw_hit, hw_miss, hw_active, in_window;
wire server_p, match_over;
wire [8:0] ball_x;
wire [7:0] ball_y;

game_fsm #(.SERVE_WAIT(5), .POINT_WAIT(5)) U1 (
    .clk(clk), .reset(reset), .tick(tick),
    .start(start), .pause_toggle(pause_toggle), .stop(stop), .swing(swing),
    .server_p(server_p), .match_over(match_over),
    .ball_at_player(ball_at_player), .ball_out(1'b0), .opp_hit(opp_hit), .opp_miss(opp_miss), .opp_dir(opp_dir),
    .hw_hit(hw_hit), .hw_miss(hw_miss), .hw_zone(hw_zone),
    .playing(playing), .paused(paused), .clear(clear), .ball_run(ball_run),
    .launch(launch), .serve(serve), .to_opp(to_opp), .ball_dir(ball_dir),
    .hw_start(hw_start), .point_p(point_p), .point_o(point_o),
    .hit_snd(hit_snd), .miss_snd(miss_snd), .point_snd(point_snd),
    .game_over(game_over), .point_show(point_show), .point_winner_p(point_winner_p), .state_out(state)
);

// window opens 12 ticks after the ball passes HIT_X, ball reaches the racket at 24 = middle of the window
hit_window #(.OPEN(12), .LEN(24)) hw (
    .clk(clk), .reset(sys_reset), .tick(tick), .start(hw_start), .swing(swing & playing),
    .active(hw_active), .in_window(in_window), .hit(hw_hit), .miss(hw_miss), .zone(hw_zone)
);

ball_stub ball (
    .clk(clk), .reset(sys_reset), .step(tick), .run(ball_run),
    .launch(launch), .serve(serve), .to_opp(to_opp), .ball_dir(ball_dir),
    .ball_x(ball_x), .ball_y(ball_y), .ball_at_player(ball_at_player), .ball_at_opp(ball_at_opp)
);

opp_stub opp (
    .clk(clk), .reset(sys_reset), .ball_at_opp(ball_at_opp), .miss_next(miss_next),
    .opp_hit(opp_hit), .opp_miss(opp_miss), .opp_dir(opp_dir)
);

tennis_score sc (
    .clk(clk), .reset(sys_reset), .point_p(point_p), .point_o(point_o),
    .pts_p(), .pts_o(), .games_p(), .games_o(), .sets_p(), .sets_o(),
    .tiebreak(), .server_p(server_p), .game_won_p(), .game_won_o(),
    .set_won_p(), .set_won_o(), .match_over(match_over), .match_winner_p(),
    .deuce(), .adv_p(), .adv_o()
);

// one clock key presses, changed on the falling edge so the design sees them cleanly
task press_swing; begin @(negedge clk) swing = 1; @(negedge clk) swing = 0; end endtask
task press_start; begin @(negedge clk) start = 1; @(negedge clk) start = 0; end endtask
task press_pause; begin @(negedge clk) pause_toggle = 1; @(negedge clk) pause_toggle = 0; end endtask
task press_stop; begin @(negedge clk) stop = 1; @(negedge clk) stop = 0; end endtask

integer errors = 0;
task must(input cond, input [255:0] name);
    begin
        if (cond) $display("ok %0s", name);
        else begin
            errors = errors + 1;
            $display("FAIL %0s (t=%0t)", name, $time);
        end
    end
endtask

// stops the sim if it gets stuck
initial begin
    #5_000_000;
    $display("tb_game_fsm: FAIL (timeout, state=%0d)", state);
    $stop;
end

reg [8:0] x1;

initial begin
    // reset
    repeat (5) @(posedge clk);
    reset = 0;
    repeat (5) @(posedge clk);
    must(state == IDLE, "idle after reset");

    // enter, player serves first
    press_start;
    wait (state == SERVE);
    must(server_p == 1, "player serves first");
    press_swing;
    repeat (3) @(posedge clk);
    must(state == TO_OPP && to_opp == 1, "space serves the ball to the opponent");

    // opponent returns it
    wait (state == TO_PLAYER);
    repeat (3) @(posedge clk);
    must(to_opp == 0, "opponent returns the ball");

    // hit 1, early in the window
    wait (state == SWING);
    wait (in_window);
    press_swing;
    wait (state == TO_OPP);
    repeat (3) @(posedge clk);
    must(ball_dir == 2'd0 && to_opp == 1, "early swing returns the ball up");

    // hit 2, middle of the window
    wait (state == SWING);
    wait (hw.cnt == 22);
    press_swing;
    wait (state == TO_OPP);
    repeat (3) @(posedge clk);
    must(ball_dir == 2'd1, "centre swing returns the ball straight");

    // hit 3, late in the window
    wait (state == SWING);
    wait (hw.cnt == 32);
    press_swing;
    wait (state == TO_OPP);
    repeat (3) @(posedge clk);
    must(ball_dir == 2'd2, "late swing returns the ball down");
    must(sc.pts_p == 0 && sc.pts_o == 0, "rally of 3 hits, no point yet");

    // no swing, opponent gets the point
    wait (state == SWING);
    wait (state == POINT);
    repeat (3) @(posedge clk);
    must(sc.pts_p == 0 && sc.pts_o == 1, "no swing is a miss, 0-15");

    // opponent misses, player gets the point
    wait (state == SERVE);
    miss_next = 1;
    press_swing;
    wait (state == POINT);
    repeat (3) @(posedge clk);
    must(sc.pts_p == 1 && sc.pts_o == 1, "opponent misses, 15-15");
    miss_next = 0;

    // swing as soon as the window timer starts, before it opens
    wait (state == SERVE);
    press_swing;
    wait (state == SWING);
    press_swing;
    wait (state == POINT);
    repeat (3) @(posedge clk);
    must(sc.pts_p == 1 && sc.pts_o == 2, "swing too early is a miss, 15-30");

    // pause while the ball is coming, it should freeze and space should do nothing
    wait (state == SERVE);
    press_swing;
    wait (state == TO_PLAYER);
    repeat (50) @(posedge clk);
    press_pause;
    repeat (5) @(posedge clk);
    must(state == PAUSE && paused == 1, "p pauses");
    x1 = ball_x;
    repeat (500) @(posedge clk);
    press_swing;
    repeat (5) @(posedge clk);
    must(ball_x == x1 && state == PAUSE, "ball frozen and space ignored while paused");
    press_pause;
    repeat (5) @(posedge clk);
    must(state == TO_PLAYER, "p resumes in the same state");

    // esc clears everything
    press_stop;
    repeat (5) @(posedge clk);
    must(state == IDLE && sc.pts_p == 0 && sc.pts_o == 0, "esc stops and clears");

    if (errors == 0) $display("tb_game_fsm: PASS");
    else $display("tb_game_fsm: FAIL (%0d errors)", errors);
    $stop;
end

endmodule
