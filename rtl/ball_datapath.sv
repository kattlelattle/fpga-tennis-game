// FSM controls travel with ball_run. Arrival events do NOT stop the ball.
// Commands are latched at 50 MHz; visual state commits at move boundaries.
// Each shot is a straight line that changes y by ANGLE over one shot length, or keeps y.
// ball_dir: 0 = cross court (toward the other half), 1 = straight, 2 = wide (toward the nearer sideline).
// Early swings go cross court, late swings go wide, so a late swing from the edge can go out.
// The line never bends or bounces. Crossing a sideline gives out_pulse (the hitter loses the point).
module ball_datapath #(
    parameter integer LEFT_SERVE_X=103, RIGHT_SERVE_X=229, SERVE_Y=130,
    parameter integer ANGLE=80, // y change of an up / down shot over SHOT_DX
    parameter integer SHOT_DX=126, // x distance of one shot, 103 to 229
    parameter integer OUT_TOP=34, OUT_BOT=226 // sidelines, ball is out past these
)(
    input logic clk, reset, move,
    input logic launch, serve, ball_run,
    input logic [1:0] ball_dir,
    input logic to_opp,
    output logic [8:0] ball_x,
    output logic [7:0] ball_y,
    output logic ball_at_player, ball_at_opp,
    output logic out_pulse, out_right,
    output logic ball_running
);
    localparam logic [8:0] DX9 = SHOT_DX;
    localparam logic [8:0] LX = LEFT_SERVE_X, RX = RIGHT_SERVE_X;
    localparam logic [7:0] SY = SERVE_Y, AN = ANGLE;
    logic pending, saved_to_opp, saved_serve, direction_x, active;
    logic [1:0] saved_dir;
    logic y_up; // 1 = y goes down the screen numbers (up on screen)
    logic [7:0] dy; // total y change over SHOT_DX x steps
    logic [8:0] err; // line drawing error, adds dy each x step

    // the command being applied this move: a new launch or the saved one
    logic [1:0] cmd_dir;
    logic cmd_serve, cmd_to_opp;
    logic [7:0] start_y;
    logic top_half; // ball is in the top half of the court when the shot starts
    always_comb begin
        ball_running = active && ball_run;
        cmd_dir = launch ? ball_dir : saved_dir;
        cmd_serve = launch ? serve : saved_serve;
        cmd_to_opp = launch ? to_opp : saved_to_opp;
        start_y = cmd_serve ? SY : ball_y;
        top_half = (start_y < 8'd130);
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            ball_x<=LEFT_SERVE_X; ball_y<=SERVE_Y;
            pending<=0; saved_to_opp<=0; saved_serve<=0; saved_dir<=1;
            direction_x<=1; active<=0; y_up<=0; dy<=0; err<=0;
            ball_at_player<=0; ball_at_opp<=0; out_pulse<=0; out_right<=0;
        end else begin
            ball_at_player<=0; ball_at_opp<=0; out_pulse<=0;
            if (launch) begin
                pending<=1; saved_dir<=ball_dir;
                saved_to_opp<=to_opp; saved_serve<=serve;
            end
            if (move) begin
                if (pending || launch) begin
                    // apply the command, serve also places the ball at the server
                    pending<=0; active<=1;
                    direction_x<=cmd_to_opp;
                    if (cmd_serve) begin
                        ball_x <= cmd_to_opp ? LX : RX;
                        ball_y <= SY;
                    end
                    // slope of the new shot
                    err<=0;
                    if (cmd_dir==2'd0) begin
                        y_up<=!top_half; dy<=AN; //cross court, away from the near sideline
                    end else if (cmd_dir==2'd2) begin
                        y_up<=top_half; dy<=AN; //wide, toward the near sideline
                    end else begin
                        y_up<=0; dy<=0;
                    end
                end else if (active && ball_run) begin
                    // out past a baseline or a sideline
                    if ((!direction_x && ball_x<=9'd33) || (direction_x && ball_x>=9'd287) ||
                        ball_y<=OUT_TOP || ball_y>=OUT_BOT) begin
                        out_right<=direction_x; out_pulse<=1; active<=0;
                    end else begin
                        if (direction_x) begin
                            ball_x<=ball_x+9'd1;
                            if (ball_x==9'd228) ball_at_opp<=1;
                        end else begin
                            ball_x<=ball_x-9'd1;
                            if (ball_x==9'd104) ball_at_player<=1;
                        end
                        // straight line: move y one pixel whenever the error passes SHOT_DX
                        if (err + dy >= DX9) begin
                            err <= err + dy - DX9;
                            if (y_up) ball_y<=ball_y-8'd1;
                            else ball_y<=ball_y+8'd1;
                        end else err <= err + dy;
                    end
                end
            end
        end
    end
endmodule
