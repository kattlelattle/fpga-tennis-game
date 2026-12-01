`timescale 1ns/1ps

// ps2 receiver, reads one byte at a time from the keyboard
module ps2_rx #(
    parameter TIMEOUT = 100000
)(
    input clk,
    input reset,
    input ps2_clk,
    input ps2_dat,
    output reg [7:0] data,
    output reg valid
);

// sync the ps2 lines to the 50mhz clock
reg [2:0] clk_s;
reg [1:0] dat_s;

always @(posedge clk) begin
    if (reset) begin
        clk_s <= 3'b111;
        dat_s <= 2'b11;
    end
    else begin
        clk_s <= {clk_s[1:0], ps2_clk};
        dat_s <= {dat_s[0], ps2_dat};
    end
end

// ps2 sends data on the falling edge of its clock
wire falling = clk_s[2] & ~clk_s[1];

reg [3:0] cnt;
reg [10:0] shreg;
reg [31:0] idle;

// shift register after taking this bit (first bit received ends up in bit 0)
wire [10:0] nxt = {dat_s[1], shreg[10:1]};

always @(posedge clk) begin
    valid <= 1'b0;
    if (reset) begin
        cnt <= 4'd0;
        idle <= 32'd0;
        shreg <= 11'd0;
        data <= 8'd0;
    end
    else if (falling) begin
        idle <= 32'd0;
        shreg <= nxt;
        if (cnt == 4'd10) begin
            cnt <= 4'd0;
            // frame is start bit (0), 8 data bits, odd parity, stop bit (1)
            if (!nxt[0] && nxt[10] && (^nxt[9:1])) begin
                data <= nxt[8:1];
                valid <= 1'b1;
            end
        end
        else begin
            cnt <= cnt + 4'd1;
        end
    end
    else begin
        // if the clock goes quiet mid frame, throw the frame away
        if (idle < TIMEOUT)
            idle <= idle + 32'd1;
        else
            cnt <= 4'd0;
    end
end

endmodule
