module tennis_core #(parameter integer FRAMES_PER_MOVE=8)(
    input logic clk, reset, swing_req,
    input logic launch, serve, ball_run,
    input logic [1:0] ball_dir,
    input logic to_opp,
    input logic opp_hit,
    input logic [3:0] pts_p,pts_o,games_p,games_o,
    input logic [1:0] sets_p,sets_o,
    input logic tiebreak,
    input logic point_show, point_winner_p,
    input logic [3:0] banner, // big text message, see banner_text
    input logic flat_view, // 1 = old top down view, 0 = 3d view
    output logic move_tick,
    output logic ball_at_player, ball_at_opp,
    output logic out_pulse, out_right, ball_running,
    output logic bounce_snd, // one clock when the ball lands on the far side
    output logic [8:0] x, colour,
    output logic [7:0] y,
    output logic plot
);
    logic [8:0] ball_x;
    logic [7:0] ball_y, player_y, player_p_y;
    logic [1:0] left_phase, right_phase;
    logic move;
    logic [31:0] frame_count;
    logic [8:0] sx; // scan position
    logic [7:0] sy;
    always_comb begin
        move=!reset && sx==9'd319 && sy==8'd239 && frame_count==FRAMES_PER_MOVE-1;
        move_tick=move;
    end
    always_ff @(posedge clk) begin
        if (reset) begin sx<=0; sy<=0; frame_count<=0; end
        else if (sx==9'd319) begin
            sx<=0;
            if (sy==8'd239) begin
                sy<=0;
                if (frame_count==FRAMES_PER_MOVE-1) frame_count<=0;
                else frame_count<=frame_count+1'b1;
            end else sy<=sy+1'b1;
        end else sx<=sx+1'b1;
    end

    // the court picture rom gives its colour one clock after the address,
    // so everything that is drawn uses the scan position delayed by one clock
    logic [8:0] bg;
    court3d_rom court(.clk(clk), .x(sx), .y(sy), .colour(bg));
    always_ff @(posedge clk) begin
        if (reset) begin x<=0; y<=0; plot<=0; end
        else begin x<=sx; y<=sy; plot<=1; end
    end

    ball_datapath ball(.clk(clk),.reset(reset),.move(move),
        .launch(launch),.serve(serve),.ball_run(ball_run),.ball_dir(ball_dir),.to_opp(to_opp),
        .ball_x(ball_x),.ball_y(ball_y),
        .ball_at_player(ball_at_player),.ball_at_opp(ball_at_opp),
        .out_pulse(out_pulse),.out_right(out_right),.ball_running(ball_running));
    player_auto player(.clk(clk),.reset(reset || (launch && serve)), // back to the middle before each serve
        .move(move && ball_running),
        .ball_y(ball_y),.player_y(player_y));
    player_auto player_left(.clk(clk),.reset(reset || (launch && serve)),
        .move(move && ball_running),
        .ball_y(ball_y),.player_y(player_p_y));
    racket_swing left_swing(.clk(clk),.reset(reset),.tick(move),
        .request(swing_req),.phase(left_phase));
    racket_swing right_swing(.clk(clk),.reset(reset),.tick(move),
        .request(opp_hit),.phase(right_phase));

    // ball height for the 3d view, from how far the ball is from the last hitter (103 or 229)
    // first arc up to the bounce 96 px later (peak 18), then a smaller arc after the bounce (peak 8)
    logic signed [9:0] dist_px;
    logic [7:0] p, q, ball_z, prev_p;
    logic [15:0] arc;
    always_comb begin
        if (to_opp) dist_px = $signed({1'b0, ball_x}) - 10'sd103;
        else dist_px = 10'sd229 - $signed({1'b0, ball_x});
        if (dist_px < 0) p = 8'd0;
        else if (dist_px > 10'sd255) p = 8'd255;
        else p = dist_px[7:0];
        q = (p >= 8'd96) ? p - 8'd96 : 8'd0;
        if (p < 8'd96) arc = p * (8'd96 - p);
        else if (q < 8'd64) arc = q * (8'd64 - q);
        else arc = 16'd0;
        ball_z = arc[14:7]; // divide by 128
    end
    always_ff @(posedge clk) begin
        if (reset) begin prev_p<=0; bounce_snd<=0; end
        else begin
            bounce_snd<=0;
            if (move) begin
                prev_p<=p;
                if (ball_running && p==8'd96 && prev_p!=8'd96) bounce_snd<=1;
            end
        end
    end

    // both views are drawn, flat_view picks one
    logic [8:0] colour_flat, colour_3d, colour_view;
    tennis_draw draw(.x(x),.y(y),.ball_x(ball_x),.ball_y(ball_y),
        .player_y(player_y),.player_p_y(player_p_y),
        .pts_p(pts_p),.pts_o(pts_o),.games_p(games_p),.games_o(games_o),
        .sets_p(sets_p),.sets_o(sets_o),.tiebreak(tiebreak),.point_show(point_show),.point_winner_p(point_winner_p),.left_phase(left_phase),.right_phase(right_phase),.colour(colour_flat));
    tennis_draw3d draw3d(.clk(clk),.x(x),.y(y),.ball_x(ball_x),.ball_y(ball_y),.ball_z(ball_z),
        .player_y(player_y),.player_p_y(player_p_y),.bg(bg),
        .left_phase(left_phase),.right_phase(right_phase),
        .pts_p(pts_p),.pts_o(pts_o),.games_p(games_p),.games_o(games_o),
        .sets_p(sets_p),.sets_o(sets_o),.tiebreak(tiebreak),
        .point_show(point_show),.point_winner_p(point_winner_p),.colour(colour_3d));

    // big text on top of either view
    logic banner_box, banner_ink;
    banner_text text(.x(x), .y(y), .msg(banner), .in_box(banner_box), .ink(banner_ink));
    always_comb begin
        colour_view = flat_view ? colour_flat : colour_3d;
        colour = colour_view;
        if (banner_box) colour = banner_ink ? 9'b111_111_111 : 9'b000_000_010;
    end
endmodule
