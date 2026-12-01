`timescale 1ns/1ps

// small helper modules for the demo

// one clock wide pulse every DIV clocks, 500000 at 50mhz is 10ms
module tick_gen #(
    parameter DIV = 500000
)(
    input clk,
    input reset,
    output reg tick
);

reg [31:0] c;

always @(posedge clk) begin
    if (reset) begin
        c <= 32'd0;
        tick <= 1'b0;
    end
    else if (c == DIV - 1) begin
        c <= 32'd0;
        tick <= 1'b1;
    end
    else begin
        c <= c + 32'd1;
        tick <= 1'b0;
    end
end

endmodule


// button (active low) to a one cycle pulse when pressed
module key_pulse (
    input clk,
    input key_n,
    output pulse
);

reg [2:0] s = 3'b000;

always @(posedge clk)
    s <= {s[1:0], ~key_n};

assign pulse = s[1] & ~s[2];

endmodule


// keeps an led on for N clocks after a pulse so you can see it
module pulse_stretch #(
    parameter N = 12500000
)(
    input clk,
    input reset,
    input pulse,
    output active
);

reg [31:0] c;

assign active = (c != 32'd0);

always @(posedge clk) begin
    if (reset)
        c <= 32'd0;
    else if (pulse)
        c <= N;
    else if (c != 0)
        c <= c - 32'd1;
end

endmodule


// 7 segment decoder for the de1-soc (active low)
// 0-9 digits, 10 = A, 11 = d, 12 = E, anything else is blank
module hex7seg (
    input [3:0] c,
    output reg [6:0] seg
);

always @(*) begin
    case (c)
        4'd0: seg = 7'b1000000;
        4'd1: seg = 7'b1111001;
        4'd2: seg = 7'b0100100;
        4'd3: seg = 7'b0110000;
        4'd4: seg = 7'b0011001;
        4'd5: seg = 7'b0010010;
        4'd6: seg = 7'b0000010;
        4'd7: seg = 7'b1111000;
        4'd8: seg = 7'b0000000;
        4'd9: seg = 7'b0010000;
        4'd10: seg = 7'b0001000;
        4'd11: seg = 7'b0100001;
        4'd12: seg = 7'b0000110;
        default: seg = 7'b1111111;
    endcase
end

endmodule


// raw point count to two digits, 0 15 30 40 Ad
// in a tiebreak just show the count
module score_digits (
    input [3:0] pts,
    input tiebreak,
    output reg [3:0] tens,
    output reg [3:0] ones
);

always @(*) begin
    if (tiebreak) begin
        //tiebreak shows the real count in decimal, 10 to 15 as 1 and the ones digit
        if (pts >= 4'd10) begin
            tens = 4'd1;
            ones = pts - 4'd10;
        end
        else begin
            tens = 4'd15;
            ones = pts;
        end
    end
    else begin
        case (pts)
            4'd0: begin
                tens = 4'd15;
                ones = 4'd0;
            end
            4'd1: begin
                tens = 4'd1;
                ones = 4'd5;
            end
            4'd2: begin
                tens = 4'd3;
                ones = 4'd0;
            end
            4'd3: begin
                tens = 4'd4;
                ones = 4'd0;
            end
            default: begin
                tens = 4'd10;
                ones = 4'd11;
            end
        endcase
    end
end

endmodule
