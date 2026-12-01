`timescale 1ns/1ps

// testbench for the keyboard, sends ps2 frames and counts the pulses
module tb_keyboard;

reg clk = 0;
reg reset = 1;
reg ps2_clk = 1;
reg ps2_dat = 1;
wire swing, start, pause_toggle, stop, key_valid;

keyboard_input dut (
    .clk(clk),
    .reset(reset),
    .ps2_clk(ps2_clk),
    .ps2_dat(ps2_dat),
    .swing(swing),
    .start(start),
    .pause_toggle(pause_toggle),
    .stop(stop),
    .key_valid(key_valid)
);

always #10 clk = ~clk; // 50mhz

integer n_swing = 0;
integer n_start = 0;
integer n_pause = 0;
integer n_stop = 0;

always @(posedge clk) begin
    if (swing) n_swing <= n_swing + 1;
    if (start) n_start <= n_start + 1;
    if (pause_toggle) n_pause <= n_pause + 1;
    if (stop) n_stop <= n_stop + 1;
end

parameter HALF = 40000; // 40us half period, about 12.5khz like a real keyboard

// sends one ps2 frame, start bit, 8 data bits (lsb first), odd parity, stop bit
task send_frame(input [7:0] b, input bad_parity);
    reg [10:0] f;
    integer i;
    begin
        f = {1'b1, (bad_parity ? ^b : ~^b), b, 1'b0};
        for (i = 0; i < 11; i = i + 1) begin
            ps2_dat = f[i];
            #(HALF) ps2_clk = 1'b0;
            #(HALF) ps2_clk = 1'b1;
        end
        ps2_dat = 1'b1;
        #(HALF*4);
    end
endtask

task send(input [7:0] b);
    begin
        send_frame(b, 1'b0);
    end
endtask

integer errors = 0;

task check(input integer got, input integer exp, input [255:0] name);
    begin
        if (got !== exp) begin
            errors = errors + 1;
            $display("FAIL %0s: got %0d expected %0d", name, got, exp);
        end
        else
            $display("ok %0s = %0d", name, got);
    end
endtask

initial begin
    repeat (5) @(posedge clk);
    reset = 0;
    repeat (5) @(posedge clk);

    // space bar
    send(8'h29);
    repeat (10) @(posedge clk);
    check(n_swing, 1, "space press gives 1 swing");

    send(8'h29);
    send(8'h29); // holding the key repeats the code
    repeat (10) @(posedge clk);
    check(n_swing, 1, "holding space gives no extra swings");

    send(8'hF0);
    send(8'h29); // release
    repeat (10) @(posedge clk);
    check(n_swing, 1, "releasing space gives no swing");

    send(8'h29);
    send(8'hF0);
    send(8'h29);
    repeat (10) @(posedge clk);
    check(n_swing, 2, "second press gives 2 swings");

    // other keys
    send(8'hE0);
    send(8'h5A);
    send(8'hE0);
    send(8'hF0);
    send(8'h5A); // keypad enter is extended so it should be ignored
    repeat (10) @(posedge clk);
    check(n_start, 0, "keypad enter ignored");

    send(8'h5A);
    send(8'h5A);
    send(8'hF0);
    send(8'h5A);
    repeat (10) @(posedge clk);
    check(n_start, 1, "enter gives 1 start");

    send(8'h4D);
    send(8'hF0);
    send(8'h4D);
    send(8'h4D);
    send(8'hF0);
    send(8'h4D);
    repeat (10) @(posedge clk);
    check(n_pause, 2, "p twice gives 2 pause toggles");

    send(8'h76);
    send(8'hF0);
    send(8'h76);
    repeat (10) @(posedge clk);
    check(n_stop, 1, "esc gives 1 stop");

    // junk
    send(8'h1C);
    send(8'hF0);
    send(8'h1C); // letter a, not used
    send_frame(8'h29, 1'b1); // space with a bad parity bit
    repeat (10) @(posedge clk);
    check(n_swing, 2, "unused key and bad parity ignored");

    send(8'hF0);
    send(8'h29);
    send(8'h29);
    send(8'hF0);
    send(8'h29);
    repeat (10) @(posedge clk);
    check(n_swing, 3, "still works after a bad frame");

    if (errors == 0)
        $display("tb_keyboard: PASS");
    else
        $display("tb_keyboard: FAIL (%0d errors)", errors);
    $stop;
end

endmodule
