`timescale 1ns/1ps

// milestone 2 top level, the whole game on one board
// keyboard -> game_fsm -> bonnie's ball / vga / sound (tennis_fsm_io), opponent lfsr, tennis_score
// enter = start, space = serve and swing, p = pause/resume, esc = stop and clear
// key0 = reset, key1 = debug point for player, key2 = debug point for opponent (only while waiting to serve)
// hex5-4 = player points, hex3-2 = opponent points, hex1-0 = games (sw0 = 1 shows sets)
// sw1 = 0 3d view, sw1 = 1 old top down view
// ledr: 0 playing, 1 paused, 2 window open, 3 hit, 4 miss, 5 deuce, 6 tiebreak, 7 match over, 8 player serves, 9 keyboard
module milestone2_top #(
    parameter TICK_DIV = 500000, // clocks per tick, 10ms, for the serve and point waits
    parameter FRAMES_PER_MOVE = 8, // ball moves 1 px every 8 frames, about 12 ms
    parameter WINDOW_LEN = 24, // hit window length in ball pixels, contact is in the middle
    parameter MISS_THRESHOLD = 26, // opponent misses about MISS_THRESHOLD/256 of balls, 26 = 1 in 10
    parameter STRETCH = 12500000 // how long leds stay on
)(
    input CLOCK_50,
    input [3:0] KEY,
    input [9:0] SW,
    input PS2_CLK,
    input PS2_DAT,
    output [9:0] LEDR,
    output [6:0] HEX0,
    output [6:0] HEX1,
    output [6:0] HEX2,
    output [6:0] HEX3,
    output [6:0] HEX4,
    output [6:0] HEX5,
    output [7:0] VGA_R,
    output [7:0] VGA_G,
    output [7:0] VGA_B,
    output VGA_HS,
    output VGA_VS,
    output VGA_BLANK_N,
    output VGA_SYNC_N,
    output VGA_CLK,
    input AUD_BCLK,
    input AUD_DACLRCK,
    output AUD_XCK,
    output AUD_DACDAT,
    inout FPGA_I2C_SCLK,
    inout FPGA_I2C_SDAT
);

wire clk = CLOCK_50;
wire reset = ~KEY[0];

//KEYBOARD
wire k_swing, k_start, k_pause, k_stop, k_valid;

keyboard_input kbd (
    .clk(clk),
    .reset(reset),
    .ps2_clk(PS2_CLK),
    .ps2_dat(PS2_DAT),
    .swing(k_swing),
    .start(k_start),
    .pause_toggle(k_pause),
    .stop(k_stop),
    .key_valid(k_valid)
);

//GAME FSM
wire playing, paused, clear, ball_run, launch, serve, to_opp, hw_start;
wire fsm_point_p, fsm_point_o, hit_snd, miss_snd, point_snd, game_over, point_show, point_winner_p;
wire [1:0] ball_dir;
wire [3:0] state;
wire ball_at_player, ball_at_opp, opp_hit, opp_miss, ball_out;
wire [1:0] opp_dir;
wire hw_hit, hw_miss, hw_active, in_window;
wire [1:0] hw_zone;
wire server_p, match_over;

wire sys_reset = reset | clear;

// 10ms tick for the fsm waits, frozen while paused
wire tick_raw;
tick_gen #(.DIV(TICK_DIV)) tg (.clk(clk), .reset(reset), .tick(tick_raw));
wire tick = tick_raw & playing;

game_fsm fsm (
    .clk(clk),
    .reset(reset),
    .tick(tick),
    .start(k_start),
    .pause_toggle(k_pause),
    .stop(k_stop),
    .swing(k_swing),
    .server_p(server_p),
    .match_over(match_over),
    .ball_at_player(ball_at_player),
    .ball_out(ball_out),
    .opp_hit(opp_hit),
    .opp_miss(opp_miss),
    .opp_dir(opp_dir),
    .hw_hit(hw_hit),
    .hw_miss(hw_miss),
    .hw_zone(hw_zone),
    .playing(playing),
    .paused(paused),
    .clear(clear),
    .ball_run(ball_run),
    .launch(launch),
    .serve(serve),
    .to_opp(to_opp),
    .ball_dir(ball_dir),
    .hw_start(hw_start),
    .point_p(fsm_point_p),
    .point_o(fsm_point_o),
    .hit_snd(hit_snd),
    .miss_snd(miss_snd),
    .point_snd(point_snd),
    .game_over(game_over),
    .point_show(point_show),
    .point_winner_p(point_winner_p),
    .state_out(state)
);

//HIT WINDOW
// ticks on bonnie's move pulse so the counter is in ball pixels
// window starts when the ball is 12 px from the racket, so contact is the middle of the window
wire move_tick;

hit_window #(.OPEN(0), .LEN(WINDOW_LEN)) hw (
    .clk(clk),
    .reset(sys_reset),
    .tick(move_tick & playing),
    .start(hw_start),
    .swing(k_swing & playing),
    .active(hw_active),
    .in_window(in_window),
    .hit(hw_hit),
    .miss(hw_miss),
    .zone(hw_zone)
);

//SCORING
wire dbg_p, dbg_o;
key_pulse kp1 (.clk(clk), .key_n(KEY[1]), .pulse(dbg_p));
key_pulse kp2 (.clk(clk), .key_n(KEY[2]), .pulse(dbg_o));

wire point_p = fsm_point_p | (dbg_p & (state == 4'd2)); //debug points only while waiting to serve
wire point_o = fsm_point_o | (dbg_o & (state == 4'd2)); //so the score and the court stay in sync

wire [3:0] pts_p, pts_o, games_p, games_o;
wire [1:0] sets_p, sets_o;
wire tiebreak, deuce, adv_p, adv_o, match_winner_p;
wire gwp, gwo, swp, swo;

tennis_score sc (
    .clk(clk),
    .reset(sys_reset),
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

//BANNER
// big text: press enter in idle, paused, out / deuce / advantage / game / set after a point, you win / you lose at the end
parameter IDLE = 4'd0, TO_OPP = 4'd3, TO_PLAYER = 4'd4, SWING = 4'd5, POINT = 4'd6, OVER = 4'd7, PAUSE = 4'd8;
reg out_flag, game_flag, set_flag; // what happened on the last point
wire rally = (state == TO_OPP) | (state == TO_PLAYER) | (state == SWING);
reg [3:0] banner;

always @(posedge clk) begin
    if (sys_reset) begin
        out_flag <= 0;
        game_flag <= 0;
        set_flag <= 0;
    end else begin
        if (point_p || point_o) begin
            out_flag <= ball_out & rally; //point ended because the ball went out
            game_flag <= 0;
            set_flag <= 0;
        end
        if (gwp || gwo) game_flag <= 1; //tennis_score pulses these one clock after the point
        if (swp || swo) set_flag <= 1;
    end
end

always @(*) begin
    banner = 4'd0;
    case (state)
        IDLE: banner = 4'd1; //press enter
        PAUSE: banner = 4'd2; //paused
        OVER: banner = match_winner_p ? 4'd8 : 4'd9; //you win / you lose
        POINT: begin
            if (set_flag) banner = 4'd7; //set
            else if (game_flag) banner = 4'd6; //game
            else if (out_flag) banner = 4'd3; //out
            else if (deuce) banner = 4'd4; //deuce
            else if (adv_p | adv_o) banner = 4'd5; //advantage
        end
        default: banner = 4'd0;
    endcase
end

//SCORE CALLER
// a few clocks after each point (once tennis_score has updated), build the umpire call and start it
// server's score first: "thirty fifteen", "fifteen all", "deuce", "advantage human", "game computer",
// "game and first set human", "game set and match human". tiebreak points are not called
parameter W_LOVE = 4'd0, W_FIFTEEN = 4'd1, W_THIRTY = 4'd2, W_FORTY = 4'd3, W_DEUCE = 4'd4,
          W_ADV = 4'd5, W_GAME = 4'd6, W_SET = 4'd7, W_AND = 4'd8, W_MATCH = 4'd9,
          W_FIRST = 4'd10, W_SECOND = 4'd11, W_ALL = 4'd12, W_HUMAN = 4'd13, W_COMPUTER = 4'd14, W_END = 4'd15;
reg [2:0] call_delay;
reg last_winner_p; // who won the last point
reg call_go;
reg [23:0] call_seq;
reg [25:0] call_wait; // counts down to the call
parameter CALL_WAIT = 26'd40000000; // 0.8 s at 50 mhz, after the point tones and short cheer
reg [23:0] seq_now;
wire [3:0] winner_name = last_winner_p ? W_HUMAN : W_COMPUTER;
wire [3:0] server_pts = server_p ? pts_p : pts_o;
wire [3:0] receiver_pts = server_p ? pts_o : pts_p;
wire [2:0] sets_done = sets_p + sets_o;

always @(*) begin
    seq_now = {6{W_END}};
    if (match_over) seq_now = {W_END, winner_name, W_MATCH, W_AND, W_SET, W_GAME};
    else if (set_flag) seq_now = {W_END, winner_name, W_SET,
                                  (sets_done == 3'd1) ? W_FIRST : W_SECOND, //winning a third set is the match
                                  W_AND, W_GAME};
    else if (game_flag) seq_now = {{4{W_END}}, winner_name, W_GAME};
    else if (tiebreak) seq_now = {6{W_END}}; //no numbers recorded
    else if (deuce) seq_now = {{5{W_END}}, W_DEUCE};
    else if (adv_p) seq_now = {{4{W_END}}, W_HUMAN, W_ADV};
    else if (adv_o) seq_now = {{4{W_END}}, W_COMPUTER, W_ADV};
    else if (server_pts == receiver_pts) seq_now = {{4{W_END}}, W_ALL, server_pts}; //fifteen all, thirty all
    else seq_now = {{4{W_END}}, receiver_pts, server_pts}; //0-3 are love to forty
end

always @(posedge clk) begin
    if (reset) begin
        call_delay <= 0;
        last_winner_p <= 0;
        call_go <= 0;
        call_seq <= {6{W_END}};
        call_wait <= 0;
    end else begin
        call_delay <= {call_delay[1:0], point_p | point_o};
        if (point_p) last_winner_p <= 1;
        else if (point_o) last_winner_p <= 0;
        // save the call once the score has updated, then wait before saying it
        if (call_delay[2]) begin
            call_seq <= seq_now;
            call_wait <= CALL_WAIT;
        end else if (call_wait != 0) call_wait <= call_wait - 1'b1;
        call_go <= (call_wait == 26'd1);
    end
end

//BONNIE'S OPPONENT, BALL, VGA AND SOUND
wire game_reset;

opponent #(.MISS_THRESHOLD(MISS_THRESHOLD)) opp (
    .clk(clk),
    .reset(game_reset), //only key0, so the lfsr doesnt restart the same sequence every game
    .ball_at_opp(ball_at_opp),
    .opp_hit(opp_hit),
    .opp_miss(opp_miss),
    .opp_dir(opp_dir)
);

tennis_fsm_io #(.FRAMES_PER_MOVE(FRAMES_PER_MOVE)) game_io (
    .CLOCK_50(CLOCK_50),
    .KEY(KEY),
    .launch(launch),
    .serve(serve),
    .ball_run(ball_run),
    .ball_dir(ball_dir),
    .to_opp(to_opp),
    .opp_hit(opp_hit | opp_miss), //opponent swings on a miss too, so you see it whiff
    .hit_snd(hit_snd),
    .miss_snd(miss_snd),
    .point_snd(point_snd),
    .swing_req(k_swing), //racket animation on every space press
    .pts_p(pts_p),
    .pts_o(pts_o),
    .games_p(games_p),
    .games_o(games_o),
    .sets_p(sets_p),
    .sets_o(sets_o),
    .tiebreak(tiebreak),
    .point_show(point_show),
    .point_winner_p(point_winner_p),
    .banner(banner),
    .flat_view(SW[1]),
    .cheer_snd(fsm_point_p), //short cheer when the player wins a point
    .cheer_big_snd(gwp), //big cheer when the player wins a game
    .boo_snd(gwo), //boo when the player loses a game
    .voice_go(call_go),
    .voice_seq(call_seq),
    .ball_at_player(ball_at_player),
    .ball_at_opp(ball_at_opp),
    .game_reset(game_reset),
    .move_tick(move_tick),
    .out_pulse(ball_out),
    .out_right(),
    .ball_running(),
    .VGA_R(VGA_R),
    .VGA_G(VGA_G),
    .VGA_B(VGA_B),
    .VGA_HS(VGA_HS),
    .VGA_VS(VGA_VS),
    .VGA_BLANK_N(VGA_BLANK_N),
    .VGA_SYNC_N(VGA_SYNC_N),
    .VGA_CLK(VGA_CLK),
    .AUD_BCLK(AUD_BCLK),
    .AUD_DACLRCK(AUD_DACLRCK),
    .AUD_XCK(AUD_XCK),
    .AUD_DACDAT(AUD_DACDAT),
    .FPGA_I2C_SCLK(FPGA_I2C_SCLK),
    .FPGA_I2C_SDAT(FPGA_I2C_SDAT),
    .audio_ready(),
    .audio_failed()
);

//HEX DISPLAY
wire [3:0] p_t, p_o, o_t, o_o;

score_digits dig_p (.pts(pts_p), .tiebreak(tiebreak), .tens(p_t), .ones(p_o));
score_digits dig_o (.pts(pts_o), .tiebreak(tiebreak), .tens(o_t), .ones(o_o));

wire show_sets = SW[0]; // sw0 picks games or sets on hex1 and hex0

hex7seg h5 (.c(p_t), .seg(HEX5));
hex7seg h4 (.c(p_o), .seg(HEX4));
hex7seg h3 (.c(o_t), .seg(HEX3));
hex7seg h2 (.c(o_o), .seg(HEX2));
hex7seg h1 (.c(show_sets ? {2'b00, sets_p} : games_p), .seg(HEX1));
hex7seg h0 (.c(show_sets ? {2'b00, sets_o} : games_o), .seg(HEX0));

//LEDS
wire s_hit, s_miss, s_key;

pulse_stretch #(.N(STRETCH)) st_hit (.clk(clk), .reset(reset), .pulse(hw_hit), .active(s_hit));
pulse_stretch #(.N(STRETCH)) st_miss (.clk(clk), .reset(reset), .pulse(hw_miss), .active(s_miss));
pulse_stretch #(.N(STRETCH)) st_key (.clk(clk), .reset(reset), .pulse(k_valid), .active(s_key));

assign LEDR = {s_key, server_p, match_over, tiebreak, deuce, s_miss, s_hit, in_window, paused, playing};

endmodule
