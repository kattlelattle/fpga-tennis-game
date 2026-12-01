// Integration SUBSYSTEM, instantiated inside your friend's board-level top.
// Instantiate opponent alongside this subsystem in the shared board top.
module tennis_fsm_io #(parameter integer FRAMES_PER_MOVE=8)(
    input logic CLOCK_50,
    input logic [3:0] KEY,
    input logic launch, serve, ball_run,
    input logic [1:0] ball_dir,
    input logic to_opp, opp_hit,
    input logic hit_snd, miss_snd, point_snd,
    input logic swing_req,
    input logic [3:0] pts_p,pts_o,games_p,games_o,
    input logic [1:0] sets_p,sets_o,
    input logic tiebreak,
    input logic point_show, point_winner_p,
    input logic [3:0] banner, // big text message
    input logic flat_view, // 1 = old top down view
    input logic cheer_snd, // short crowd cheer when the player wins a point
    input logic cheer_big_snd, // long cheer when the player wins a game
    input logic boo_snd, // boo when the player loses a game
    input logic voice_go, // start an umpire call
    input logic [23:0] voice_seq, // the words of the call, see voice_player
    output logic ball_at_player, ball_at_opp,
    output logic game_reset, move_tick,
    output logic out_pulse, out_right, ball_running,
    output wire [7:0] VGA_R, VGA_G, VGA_B,
    output wire VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK,
    input wire AUD_BCLK, AUD_DACLRCK,
    output wire AUD_XCK, AUD_DACDAT,
    inout wire FPGA_I2C_SCLK, FPGA_I2C_SDAT,
    output wire audio_ready, audio_failed
);
    logic [1:0] reset_sync;
    logic reset;
    logic [8:0] x, colour;
    logic [7:0] y;
    logic plot;
    logic bounce_snd;
    always_ff @(posedge CLOCK_50 or negedge KEY[0]) begin
        if (!KEY[0]) reset_sync<=0;
        else reset_sync<={reset_sync[0],1'b1};
    end
    always_comb begin reset=!reset_sync[1]; game_reset=reset; end
    tennis_core #(.FRAMES_PER_MOVE(FRAMES_PER_MOVE)) core(
        .clk(CLOCK_50),.reset(reset),.swing_req(swing_req),
        .launch(launch),.serve(serve),.ball_run(ball_run),.ball_dir(ball_dir),.to_opp(to_opp),.opp_hit(opp_hit),
        .ball_at_player(ball_at_player),.ball_at_opp(ball_at_opp),
        .out_pulse(out_pulse),.out_right(out_right),.ball_running(ball_running),
        .pts_p(pts_p),.pts_o(pts_o),.games_p(games_p),.games_o(games_o),
        .sets_p(sets_p),.sets_o(sets_o),.tiebreak(tiebreak),.point_show(point_show),.point_winner_p(point_winner_p),.banner(banner),.flat_view(flat_view),.bounce_snd(bounce_snd),.move_tick(move_tick),
        .x(x),.y(y),.colour(colour),.plot(plot));
    de1soc_audio audio(.clk50(CLOCK_50),.reset(reset),
        .hit_snd(hit_snd),.miss_snd(miss_snd),.point_snd(point_snd),
        .bounce_snd(bounce_snd),.cheer_snd(cheer_snd),.cheer_big_snd(cheer_big_snd),.boo_snd(boo_snd),
        .voice_go(voice_go),.voice_seq(voice_seq),
        .AUD_BCLK(AUD_BCLK),.AUD_DACLRCK(AUD_DACLRCK),
        .AUD_XCK(AUD_XCK),.AUD_DACDAT(AUD_DACDAT),
        .FPGA_I2C_SCLK(FPGA_I2C_SCLK),.FPGA_I2C_SDAT(FPGA_I2C_SDAT),
        .ready(audio_ready),.failed(audio_failed));
    vga_adapter #(
        .RESOLUTION("320x240"),
        .COLOR_DEPTH(9),
        .BACKGROUND_IMAGE("black_320_9.mif")
    ) adapter (
        .resetn(!reset), .clock(CLOCK_50),
        .color(colour), .x(x), .y(y), .write(plot),
        .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B),
        .VGA_HS(VGA_HS), .VGA_VS(VGA_VS),
        .VGA_BLANK_N(VGA_BLANK_N), .VGA_SYNC_N(VGA_SYNC_N), .VGA_CLK(VGA_CLK)
    );
endmodule
