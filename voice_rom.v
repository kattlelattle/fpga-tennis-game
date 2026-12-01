`timescale 1ns/1ps

// recorded umpire words, 8 bit signed samples at 8 kHz, loaded from voice_rom.mif
// q comes out one clock after addr
module voice_rom (
    input clk,
    input [15:0] addr,
    output [7:0] q
);

altsyncram rom (
    .clock0(clk),
    .address_a(addr),
    .q_a(q)
);
defparam
    rom.operation_mode = "ROM",
    rom.width_a = 8,
    rom.widthad_a = 16,
    rom.numwords_a = 65536,
    rom.outdata_reg_a = "UNREGISTERED",
    rom.init_file = "voice_rom.mif",
    rom.lpm_type = "altsyncram",
    rom.clock_enable_input_a = "BYPASS",
    rom.clock_enable_output_a = "BYPASS",
    rom.intended_device_family = "Cyclone V";

endmodule
