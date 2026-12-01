// 3D (Wii-style) view. Camera behind the player, court drawn in perspective.
// Game logic stays in flat court units: ball_x = along the court, ball_y = across, ball_z = height.
// persp_lut turns a court position into a screen row and a scale (screen px per court unit, x256).
// The court picture comes from court3d_320_9.mif (bg input), sprites are drawn on top.
module tennis_draw3d #(
    parameter integer NEAR_CX=80, // where the player stands along the court
    parameter integer FAR_CX=240  // where the opponent stands
)(
    input logic clk,
    input logic [8:0] x, ball_x,
    input logic [7:0] y, ball_y, ball_z, player_y, player_p_y,
    input logic [8:0] bg, // court picture colour at this pixel
    input logic [1:0] left_phase, right_phase,
    input logic [3:0] pts_p,pts_o,games_p,games_o,
    input logic [1:0] sets_p,sets_o,
    input logic tiebreak,
    input logic point_show, point_winner_p,
    output logic [8:0] colour
);
    localparam logic [8:0] NCX = NEAR_CX, FCX = FAR_CX;
    localparam logic [7:0] RACKET_OFF = 8'd16; // body to racket centre, in court units across
    logic score_ink;
    tennis_scoreboard scoreboard(.x(x),.y(y),.pts_p(pts_p),.pts_o(pts_o),
        .games_p(games_p),.games_o(games_o),.sets_p(sets_p),.sets_o(sets_o),
        .tiebreak(tiebreak),.ink(score_ink));

    // perspective for the ball and both players
    logic [7:0] b_row, n_row, f_row;
    logic [9:0] b_s, n_s, f_s;
    persp_lut pb(.cx(ball_x), .sy(b_row), .s(b_s));
    persp_lut pn(.cx(NCX), .sy(n_row), .s(n_s));
    persp_lut pf(.cx(FCX), .sy(f_row), .s(f_s));

    // court units times scale, as signed screen pixels
    function automatic logic signed [11:0] scl(input logic signed [8:0] u, input logic [9:0] s);
        logic signed [20:0] p;
        begin
            p = u * $signed({1'b0, s});
            scl = p[19:8];
        end
    endfunction
    // screen column of a point across the court
    function automatic logic signed [11:0] col_of(input logic [7:0] cy, input logic [9:0] s);
        begin
            col_of = 12'sd160 + scl($signed({1'b0, cy}) - 9'sd130, s);
        end
    endfunction

    logic signed [11:0] X, Y;
    logic signed [11:0] bx, by, gy, br, dx, dy, dyb;
    logic signed [11:0] nx, ny, fx, fy;
    logic in_ball, in_shadow;

    // one player sprite: legs, shirt, head, racket. mirror = 1 for the opponent (faces the camera)
    // racket_left = 1 puts the racket on the left of the screen: the left handed player seen from behind,
    // and the right handed opponent seen from the front
    function automatic logic [8:0] player_pixel(
        input logic signed [11:0] X, Y, px, py,
        input logic [9:0] s, input logic [1:0] phase, input logic mirror, input logic racket_left,
        input logic [8:0] shirt, input logic [8:0] hair, input logic [8:0] old);
        logic signed [11:0] rx0, rx1, ry0, ry1, t0, t1;
        logic signed [8:0] a0, a1, b0, b1;
        begin
            player_pixel = old;
            // legs
            if (X >= px - scl(9'sd5, s) && X <= px + scl(9'sd5, s) && Y >= py - scl(9'sd13, s) && Y <= py)
                player_pixel = 9'b001_001_011;
            // shirt
            if (X >= px - scl(9'sd8, s) && X <= px + scl(9'sd8, s) && Y >= py - scl(9'sd30, s) && Y < py - scl(9'sd13, s))
                player_pixel = shirt;
            // head, hair on top (or on the back of the head for the player, who faces away)
            if (X >= px - scl(9'sd5, s) && X <= px + scl(9'sd5, s) && Y >= py - scl(9'sd41, s) && Y < py - scl(9'sd30, s)) begin
                if (!mirror || Y < py - scl(9'sd38, s)) player_pixel = hair;
                else player_pixel = 9'b111_101_100;
            end
            // racket head position for each swing phase, in court units from the feet
            a0=9'sd11; a1=9'sd21; b0=-9'sd32; b1=-9'sd19;            // ready, at the side
            if (phase==2'd1) begin a0=9'sd16; a1=9'sd26; b0=-9'sd40; b1=-9'sd27; end   // backswing
            else if (phase==2'd2) begin a0=9'sd11; a1=9'sd21; b0=-9'sd27; b1=-9'sd14; end // contact at the side, a bit lower
            else if (phase==2'd3) begin a0=-9'sd21; a1=-9'sd11; b0=-9'sd46; b1=-9'sd34; end // follow through
            if (racket_left) begin t0 = -scl(a1, s); t1 = -scl(a0, s); end
            else begin t0 = scl(a0, s); t1 = scl(a1, s); end
            rx0 = px + t0; rx1 = px + t1;
            ry0 = py + scl(b0, s); ry1 = py + scl(b1, s);
            if (X >= rx0 && X <= rx1 && Y >= ry0 && Y <= ry1) begin
                if (X == rx0 || X == rx1 || Y == ry0 || Y == ry1) player_pixel = 9'b111_111_111; // frame
                else player_pixel = 9'b101_101_101; // strings
            end
        end
    endfunction

    // sprite positions only change once per frame, so they are registered to keep the pixel path short
    always_ff @(posedge clk) begin
        bx <= col_of(ball_y, b_s);
        gy <= {4'b0000, b_row};
        by <= {4'b0000, b_row} - scl($signed({1'b0, ball_z}), b_s);
        br <= 12'sd1 + {5'b00000, b_s[9:7]};
        // bodies are drawn RACKET_OFF court units to the right of the tracked y,
        // so the racket (on the left of the screen) is where the ball is, not the body
        nx <= col_of(player_p_y + RACKET_OFF, n_s);
        fx <= col_of(player_y + RACKET_OFF, f_s);
    end

    always_comb begin
        X = {3'b000, x};
        Y = {4'b0000, y};
        dx = X - bx; dy = Y - by; dyb = Y - gy;
        in_ball = (dx >= -br) && (dx <= br) && (dy >= -br) && (dy <= br) &&
                  (dx*dx + dy*dy <= br*br + br);
        in_shadow = (dx >= -br) && (dx <= br) && (dyb >= -(br >>> 1)) && (dyb <= (br >>> 1));
        ny = {4'b0000, n_row};
        fy = {4'b0000, f_row};

        colour = bg;
        if (in_shadow && y >= 8'd25) colour = 9'b001_010_000;
        // opponent (far, small, blue shirt, faces the camera)
        colour = player_pixel(X, Y, fx, fy, f_s, right_phase, 1'b1, 1'b1, 9'b001_011_111, 9'b010_001_000, colour);
        // player (near, big, yellow shirt, seen from behind)
        colour = player_pixel(X, Y, nx, ny, n_s, left_phase, 1'b0, 1'b1, 9'b111_110_000, 9'b011_010_000, colour);
        if (in_ball && y >= 8'd25) colour = 9'b110_111_000;
        if (y < 8'd25) colour = score_ink ? 9'b111_111_111 : 9'b000_000_000;
        // point frame: yellow = player won the point, blue = opponent won
        if (point_show && y >= 8'd25 &&
            (x < 9'd4 || x > 9'd315 || y < 8'd29 || y > 8'd235))
            colour = point_winner_p ? 9'b111_111_000 : 9'b001_011_111;
    end
endmodule
