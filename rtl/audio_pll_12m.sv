// Cyclone V Altera PLL IP, replacing the previous ALTPLL wrapper.
// Quartus must resolve altera_pll from its device/IP library.
module audio_pll_12m(input wire clk50, reset,
    output wire clk12, locked);
    wire [0:0] clocks;
    altera_pll #(
        .fractional_vco_multiplier("false"),
        .reference_clock_frequency("50.0 MHz"),
        .operation_mode("direct"), .number_of_clocks(1),
        .output_clock_frequency0("12.0 MHz"),
        .phase_shift0("0 ps"), .duty_cycle0(50),
        .pll_type("General"), .pll_subtype("General")
    ) pll(
        .refclk(clk50), .rst(reset), .outclk(clocks), .locked(locked),
        .fbclk(1'b0), .fboutclk()
    );
    assign clk12=clocks[0];
endmodule
