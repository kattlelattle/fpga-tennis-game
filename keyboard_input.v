`timescale 1ns/1ps

// keyboard block, ps2 receiver + key decoder
module keyboard_input (
    input clk,
    input reset,
    input ps2_clk,
    input ps2_dat,
    output swing,
    output start,
    output pause_toggle,
    output stop,
    output key_valid // pulses on any good byte, just for an led
);

wire [7:0] data;

ps2_rx rx (
    .clk(clk),
    .reset(reset),
    .ps2_clk(ps2_clk),
    .ps2_dat(ps2_dat),
    .data(data),
    .valid(key_valid)
);

key_decoder dec (
    .clk(clk),
    .reset(reset),
    .data(data),
    .valid(key_valid),
    .swing(swing),
    .start(start),
    .pause_toggle(pause_toggle),
    .stop(stop)
);

endmodule
