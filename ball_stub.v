`timescale 1ns/1ps

// stand-in for bonnie's ball datapath, only so the fsm can be tested before we merge
// horizontal court, player on the left, opponent on the right, ball moves 1 px per step
// launch starts the ball, serve also moves it to the server first
// ball_at_player pulses when the ball gets to HIT_X going left (start of the hit window)
// ball_at_opp pulses when the ball gets to OPP_X going right
module ball_stub #(
    parameter PLAYER_X = 16, // player racket
    parameter OPP_X = 304, // opponent racket
    parameter HIT_X = 40, // hit window starts here
    parameter TOP_Y = 74, // ball stays inside the doubles lines
    parameter BOT_Y = 194,
    parameter MID_Y = 134
)(
    input clk,
    input reset,
    input step, // one pixel of movement
    input run, // from the fsm, 0 freezes the ball
    input launch,
    input serve,
    input to_opp,
    input [1:0] ball_dir, // 0 up, 1 straight, 2 down
    output reg [8:0] ball_x,
    output reg [7:0] ball_y,
    output reg ball_at_player,
    output reg ball_at_opp
);

reg moving;
reg right; // 1 = moving toward the opponent
reg [1:0] dir;

always @(posedge clk) begin
    ball_at_player <= 0;
    ball_at_opp <= 0;
    if (reset) begin
        ball_x <= PLAYER_X;
        ball_y <= MID_Y;
        moving <= 0;
        right <= 1;
        dir <= 2'd1;
    end else if (launch) begin
        moving <= 1;
        right <= to_opp;
        dir <= ball_dir;
        if (serve) begin
            ball_x <= to_opp ? PLAYER_X : OPP_X; //serve starts at the server
            ball_y <= MID_Y;
        end
    end else if (step && run && moving) begin
        //x, the direction of travel
        if (right) begin
            if (ball_x == OPP_X) begin
                moving <= 0;
                ball_at_opp <= 1;
            end else ball_x <= ball_x + 1;
        end else begin
            if (ball_x == PLAYER_X) moving <= 0;
            else ball_x <= ball_x - 1;
            if (ball_x == HIT_X + 1) ball_at_player <= 1; //next x is HIT_X
        end
        //y, up or down across the court
        if (dir == 2'd0 && ball_y > TOP_Y) ball_y <= ball_y - 1;
        else if (dir == 2'd2 && ball_y < BOT_Y) ball_y <= ball_y + 1;
    end
end

endmodule
