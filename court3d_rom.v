`timescale 1ns/1ps

// 3d court picture rom, 320x240, 9-bit colour, loaded from court3d_320_9.mif (made by tools/make_3d.py)
// colour comes out one clock after x and y go in
module court3d_rom (
    input clk,
    input [8:0] x,
    input [7:0] y,
    output [8:0] colour
);

wire [16:0] address = {1'b0, y, 8'd0} + {3'b000, y, 6'd0} + {8'd0, x}; //y*320 + x, same as vga_address_translator

altsyncram rom (
    .clock0(clk),
    .address_a(address),
    .q_a(colour)
);
defparam
    rom.operation_mode = "ROM",
    rom.width_a = 9,
    rom.widthad_a = 17,
    rom.numwords_a = 76800,
    rom.outdata_reg_a = "UNREGISTERED",
    rom.init_file = "court3d_320_9.mif",
    rom.lpm_type = "altsyncram",
    rom.clock_enable_input_a = "BYPASS",
    rom.clock_enable_output_a = "BYPASS",
    rom.intended_device_family = "Cyclone V";

endmodule
