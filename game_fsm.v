`timescale 1ns/1ps

// game fsm for milestone 2, replaces game_ctrl
// idle -> (enter) -> clear -> place -> serve -> rally -> point -> place -> serve ... -> over
// place puts the ball back at the server before every serve
// rally is to_opp (ball going to the opponent), to_player, swing (hit window open)
// p pauses from any play state and goes back to the same state, esc always goes to idle
module game_fsm #(
    parameter SERVE_WAIT = 100, // ticks before the opponent serves, 1 s
    parameter POINT_WAIT = 150 // ticks the ball stays stopped after a point, 1.5 s
)(
    input clk,
    input reset,
    input tick,
    input start, // enter
    input pause_toggle, // p
    input stop, // esc
    input swing, // space
    input server_p, // from tennis_score, 1 = player serves
    input match_over, // from tennis_score
    input ball_at_player, // from ball datapath, ball reached the start of the hit window
    input ball_out, // from ball datapath, ball crossed a sideline or baseline
    input opp_hit, // from opponent, it returns the ball
    input opp_miss, // from opponent, it misses
    input [1:0] opp_dir, // from opponent, direction of its return
    input hw_hit, // from hit_window
    input hw_miss, // from hit_window
    input [1:0] hw_zone, // from hit_window, 0 early 1 centre 2 late
    output playing, // in a play state and not paused
    output paused,
    output clear, // resets the score and the hit window
    output ball_run, // ball datapath only moves when this is 1
    output reg launch, // one clock pulse, ball starts moving
    output reg serve, // one clock pulse with launch, put the ball at the server first
    output reg to_opp, // 1 = ball goes right to the opponent, 0 = left to the player
    output reg [1:0] ball_dir, // 0 up, 1 straight, 2 down
    output reg hw_start, // starts the hit window
    output reg point_p, // to tennis_score
    output reg point_o, // to tennis_score
    output reg hit_snd, // to sound
    output reg miss_snd, // to sound
    output reg point_snd, // to sound
    output reg game_over, // match finished, waiting for enter
    output point_show, // 1 while a point is being shown, for the frame on the vga
    output reg point_winner_p, // who won the last point, 1 = player
    output [3:0] state_out // for leds and modelsim
);

parameter IDLE = 4'd0, CLEAR = 4'd1, SERVE = 4'd2, TO_OPP = 4'd3, TO_PLAYER = 4'd4,
          SWING = 4'd5, POINT = 4'd6, OVER = 4'd7, PAUSE = 4'd8, PLACE = 4'd9;
parameter UP = 2'd0, STRAIGHT = 2'd1, DOWN = 2'd2;

reg [3:0] state, next_state;
reg [3:0] resume_state; // where to go back to after pause
reg [7:0] wait_cnt; // counts ticks in serve and point
reg wait_clear;
reg go; // launch the ball next clock
reg go_serve;
reg go_to_opp;
reg [1:0] go_dir;

wire in_play = (state == SERVE) | (state == TO_OPP) | (state == TO_PLAYER) | (state == SWING) | (state == POINT) | (state == PLACE);

//FINITE STATE MACHINE
//state flip-flops
always @(posedge clk) begin
    if (reset) state <= IDLE;
    else state <= next_state;
end

//remember where we paused
always @(posedge clk) begin
    if (reset) resume_state <= SERVE;
    else if (next_state == PAUSE && state != PAUSE) resume_state <= state;
end

//next-state logic and control signals
always @(*) begin
    //default values
    next_state = state;
    go = 0; go_serve = 0; go_to_opp = 0; go_dir = STRAIGHT;
    hw_start = 0; point_p = 0; point_o = 0;
    hit_snd = 0; miss_snd = 0; point_snd = 0;
    game_over = 0;

    case (state)
        IDLE: if (start) next_state = CLEAR;
        CLEAR: next_state = PLACE;
        PLACE: begin
            //put the ball at the server, ball_run is 0 so it waits there
            go = 1; go_serve = 1; go_to_opp = server_p; go_dir = STRAIGHT;
            next_state = SERVE;
        end
        SERVE: begin
            if (server_p) begin
                //player serves by pressing space
                if (swing) begin
                    go = 1; go_serve = 1; go_to_opp = 1; go_dir = STRAIGHT;
                    hit_snd = 1;
                    next_state = TO_OPP;
                end
            end else if (wait_cnt == SERVE_WAIT) begin
                //opponent serves by itself after a short wait
                go = 1; go_serve = 1; go_to_opp = 0; go_dir = opp_dir;
                hit_snd = 1;
                next_state = TO_PLAYER;
            end
        end
        TO_OPP: begin
            if (ball_out) begin
                point_o = 1; miss_snd = 1; //player hit it out
                next_state = POINT;
            end else if (opp_hit) begin
                go = 1; go_to_opp = 0; go_dir = opp_dir;
                hit_snd = 1;
                next_state = TO_PLAYER;
            end else if (opp_miss) begin
                point_p = 1; point_snd = 1;
                next_state = POINT;
            end
        end
        TO_PLAYER: begin
            if (ball_out) begin
                point_p = 1; point_snd = 1; //opponent hit it out
                next_state = POINT;
            end else if (ball_at_player) begin
                hw_start = 1; //ball is close, open the hit window timer
                next_state = SWING;
            end
        end
        SWING: begin
            if (ball_out) begin
                point_p = 1; point_snd = 1; //opponent hit it out
                next_state = POINT;
            end else if (hw_hit) begin
                //swing timing picks the direction of the return
                go = 1; go_to_opp = 1; go_dir = hw_zone;
                hit_snd = 1;
                next_state = TO_OPP;
            end else if (hw_miss) begin
                point_o = 1; miss_snd = 1;
                next_state = POINT;
            end
        end
        POINT: begin
            //score updates during the wait, so match_over is ready at the end
            if (wait_cnt == POINT_WAIT) begin
                if (match_over) next_state = OVER;
                else next_state = PLACE;
            end
        end
        OVER: begin
            game_over = 1;
            if (start) next_state = CLEAR;
        end
        PAUSE: if (pause_toggle) next_state = resume_state;
        default: next_state = IDLE;
    endcase

    //only pause when nothing else is happening this clock, so a point or a hit is never lost
    if (in_play && state != PLACE && pause_toggle && next_state == state) next_state = PAUSE;
    if (stop) next_state = IDLE; //esc always goes back to idle
    //new state starts its wait from 0, but pausing and resuming keep the wait where it was
    wait_clear = (next_state != state) && (state != PAUSE) && (next_state != PAUSE);
end

//wait counter for serve and point
always @(posedge clk) begin
    if (reset || wait_clear) wait_cnt <= 0;
    else if (tick && wait_cnt != 8'd255) wait_cnt <= wait_cnt + 1;
end

//ball outputs are registered so launch, serve, to_opp and ball_dir all change on the same clock
always @(posedge clk) begin
    if (reset || clear) begin
        launch <= 0;
        serve <= 0;
        to_opp <= 1;
        ball_dir <= STRAIGHT;
    end else begin
        launch <= go;
        serve <= go_serve;
        if (go) begin
            to_opp <= go_to_opp;
            ball_dir <= go_dir;
        end
    end
end

//remember who won the last point for the frame colour
always @(posedge clk) begin
    if (reset) point_winner_p <= 0;
    else if (point_p) point_winner_p <= 1;
    else if (point_o) point_winner_p <= 0;
end

//outputs
assign playing = in_play;
assign paused = (state == PAUSE);
assign clear = (state == CLEAR) | stop;
assign ball_run = (state == TO_OPP) | (state == TO_PLAYER) | (state == SWING) | (state == POINT); //ball keeps flying out after a miss
assign point_show = (state == POINT);
assign state_out = state;

endmodule
