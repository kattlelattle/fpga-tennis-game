`timescale 1ns/1ps

// big text in the middle of the court for title, pause, out, deuce, game, set and match end
// 5x7 font drawn 3 times bigger, each letter is a 16 px cell, the text is centred at x = 160
// msg: 0 none, 1 PRESS ENTER, 2 PAUSED, 3 OUT, 4 DEUCE, 5 ADVANTAGE, 6 GAME, 7 SET, 8 YOU WIN, 9 YOU LOSE
module banner_text (
    input [8:0] x,
    input [7:0] y,
    input [3:0] msg,
    output in_box, // dark box behind the text
    output ink // letter pixel
);

parameter TOP = 8'd116; // first row of the letters

reg [3:0] len; // number of letters
always @(*) begin
    case (msg)
        4'd1: len = 4'd11; //press enter
        4'd2: len = 4'd6; //paused
        4'd3: len = 4'd3; //out
        4'd4: len = 4'd5; //deuce
        4'd5: len = 4'd9; //advantage
        4'd6: len = 4'd4; //game
        4'd7: len = 4'd3; //set
        4'd8: len = 4'd7; //you win
        4'd9: len = 4'd8; //you lose
        default: len = 4'd0;
    endcase
end

wire [8:0] x0 = 9'd160 - {2'b00, len, 3'b000}; //left edge, len*8 left of the centre
wire [8:0] rel_x = x - x0;
wire [7:0] rel_y = y - TOP;
wire in_text = (msg != 4'd0) && (x >= x0) && (rel_x < {1'b0, len, 4'b0000}) && (y >= TOP) && (rel_y < 8'd21);
wire [3:0] idx = rel_x[7:4]; //which letter
wire [3:0] cx = rel_x[3:0]; //pixel inside the 16 px cell

//font pixel column and row, each font pixel is 3x3 screen pixels
wire [2:0] col = (cx < 4'd3) ? 3'd0 : (cx < 4'd6) ? 3'd1 : (cx < 4'd9) ? 3'd2 : (cx < 4'd12) ? 3'd3 : 3'd4;
wire [2:0] row = (rel_y < 8'd3) ? 3'd0 : (rel_y < 8'd6) ? 3'd1 : (rel_y < 8'd9) ? 3'd2 : (rel_y < 8'd12) ? 3'd3 :
                 (rel_y < 8'd15) ? 3'd4 : (rel_y < 8'd18) ? 3'd5 : 3'd6;

//letter code at position idx of message msg, 0 = space
reg [4:0] ch;
always @(*) begin
    case ({msg, idx})
        {4'd1, 4'd0}: ch = 5'd11; //P
        {4'd1, 4'd1}: ch = 5'd12; //R
        {4'd1, 4'd2}: ch = 5'd4; //E
        {4'd1, 4'd3}: ch = 5'd13; //S
        {4'd1, 4'd4}: ch = 5'd13; //S
        {4'd1, 4'd6}: ch = 5'd4; //E
        {4'd1, 4'd7}: ch = 5'd9; //N
        {4'd1, 4'd8}: ch = 5'd14; //T
        {4'd1, 4'd9}: ch = 5'd4; //E
        {4'd1, 4'd10}: ch = 5'd12; //R
        {4'd2, 4'd0}: ch = 5'd11; //P
        {4'd2, 4'd1}: ch = 5'd1; //A
        {4'd2, 4'd2}: ch = 5'd15; //U
        {4'd2, 4'd3}: ch = 5'd13; //S
        {4'd2, 4'd4}: ch = 5'd4; //E
        {4'd2, 4'd5}: ch = 5'd3; //D
        {4'd3, 4'd0}: ch = 5'd10; //O
        {4'd3, 4'd1}: ch = 5'd15; //U
        {4'd3, 4'd2}: ch = 5'd14; //T
        {4'd4, 4'd0}: ch = 5'd3; //D
        {4'd4, 4'd1}: ch = 5'd4; //E
        {4'd4, 4'd2}: ch = 5'd15; //U
        {4'd4, 4'd3}: ch = 5'd2; //C
        {4'd4, 4'd4}: ch = 5'd4; //E
        {4'd5, 4'd0}: ch = 5'd1; //A
        {4'd5, 4'd1}: ch = 5'd3; //D
        {4'd5, 4'd2}: ch = 5'd16; //V
        {4'd5, 4'd3}: ch = 5'd1; //A
        {4'd5, 4'd4}: ch = 5'd9; //N
        {4'd5, 4'd5}: ch = 5'd14; //T
        {4'd5, 4'd6}: ch = 5'd1; //A
        {4'd5, 4'd7}: ch = 5'd5; //G
        {4'd5, 4'd8}: ch = 5'd4; //E
        {4'd6, 4'd0}: ch = 5'd5; //G
        {4'd6, 4'd1}: ch = 5'd1; //A
        {4'd6, 4'd2}: ch = 5'd8; //M
        {4'd6, 4'd3}: ch = 5'd4; //E
        {4'd7, 4'd0}: ch = 5'd13; //S
        {4'd7, 4'd1}: ch = 5'd4; //E
        {4'd7, 4'd2}: ch = 5'd14; //T
        {4'd8, 4'd0}: ch = 5'd18; //Y
        {4'd8, 4'd1}: ch = 5'd10; //O
        {4'd8, 4'd2}: ch = 5'd15; //U
        {4'd8, 4'd4}: ch = 5'd17; //W
        {4'd8, 4'd5}: ch = 5'd6; //I
        {4'd8, 4'd6}: ch = 5'd9; //N
        {4'd9, 4'd0}: ch = 5'd18; //Y
        {4'd9, 4'd1}: ch = 5'd10; //O
        {4'd9, 4'd2}: ch = 5'd15; //U
        {4'd9, 4'd4}: ch = 5'd7; //L
        {4'd9, 4'd5}: ch = 5'd10; //O
        {4'd9, 4'd6}: ch = 5'd13; //S
        {4'd9, 4'd7}: ch = 5'd4; //E
        default: ch = 5'd0;
    endcase
end

//one row of the letter, bit 4 is the left column
reg [4:0] bits;
always @(*) begin
    case ({ch, row})
        {5'd1, 3'd0}: bits = 5'b01110; //A
        {5'd1, 3'd1}: bits = 5'b10001; //A
        {5'd1, 3'd2}: bits = 5'b10001; //A
        {5'd1, 3'd3}: bits = 5'b11111; //A
        {5'd1, 3'd4}: bits = 5'b10001; //A
        {5'd1, 3'd5}: bits = 5'b10001; //A
        {5'd1, 3'd6}: bits = 5'b10001; //A
        {5'd2, 3'd0}: bits = 5'b01110; //C
        {5'd2, 3'd1}: bits = 5'b10001; //C
        {5'd2, 3'd2}: bits = 5'b10000; //C
        {5'd2, 3'd3}: bits = 5'b10000; //C
        {5'd2, 3'd4}: bits = 5'b10000; //C
        {5'd2, 3'd5}: bits = 5'b10001; //C
        {5'd2, 3'd6}: bits = 5'b01110; //C
        {5'd3, 3'd0}: bits = 5'b11110; //D
        {5'd3, 3'd1}: bits = 5'b10001; //D
        {5'd3, 3'd2}: bits = 5'b10001; //D
        {5'd3, 3'd3}: bits = 5'b10001; //D
        {5'd3, 3'd4}: bits = 5'b10001; //D
        {5'd3, 3'd5}: bits = 5'b10001; //D
        {5'd3, 3'd6}: bits = 5'b11110; //D
        {5'd4, 3'd0}: bits = 5'b11111; //E
        {5'd4, 3'd1}: bits = 5'b10000; //E
        {5'd4, 3'd2}: bits = 5'b10000; //E
        {5'd4, 3'd3}: bits = 5'b11110; //E
        {5'd4, 3'd4}: bits = 5'b10000; //E
        {5'd4, 3'd5}: bits = 5'b10000; //E
        {5'd4, 3'd6}: bits = 5'b11111; //E
        {5'd5, 3'd0}: bits = 5'b01110; //G
        {5'd5, 3'd1}: bits = 5'b10001; //G
        {5'd5, 3'd2}: bits = 5'b10000; //G
        {5'd5, 3'd3}: bits = 5'b10111; //G
        {5'd5, 3'd4}: bits = 5'b10001; //G
        {5'd5, 3'd5}: bits = 5'b10001; //G
        {5'd5, 3'd6}: bits = 5'b01111; //G
        {5'd6, 3'd0}: bits = 5'b01110; //I
        {5'd6, 3'd1}: bits = 5'b00100; //I
        {5'd6, 3'd2}: bits = 5'b00100; //I
        {5'd6, 3'd3}: bits = 5'b00100; //I
        {5'd6, 3'd4}: bits = 5'b00100; //I
        {5'd6, 3'd5}: bits = 5'b00100; //I
        {5'd6, 3'd6}: bits = 5'b01110; //I
        {5'd7, 3'd0}: bits = 5'b10000; //L
        {5'd7, 3'd1}: bits = 5'b10000; //L
        {5'd7, 3'd2}: bits = 5'b10000; //L
        {5'd7, 3'd3}: bits = 5'b10000; //L
        {5'd7, 3'd4}: bits = 5'b10000; //L
        {5'd7, 3'd5}: bits = 5'b10000; //L
        {5'd7, 3'd6}: bits = 5'b11111; //L
        {5'd8, 3'd0}: bits = 5'b10001; //M
        {5'd8, 3'd1}: bits = 5'b11011; //M
        {5'd8, 3'd2}: bits = 5'b10101; //M
        {5'd8, 3'd3}: bits = 5'b10101; //M
        {5'd8, 3'd4}: bits = 5'b10001; //M
        {5'd8, 3'd5}: bits = 5'b10001; //M
        {5'd8, 3'd6}: bits = 5'b10001; //M
        {5'd9, 3'd0}: bits = 5'b10001; //N
        {5'd9, 3'd1}: bits = 5'b11001; //N
        {5'd9, 3'd2}: bits = 5'b10101; //N
        {5'd9, 3'd3}: bits = 5'b10011; //N
        {5'd9, 3'd4}: bits = 5'b10001; //N
        {5'd9, 3'd5}: bits = 5'b10001; //N
        {5'd9, 3'd6}: bits = 5'b10001; //N
        {5'd10, 3'd0}: bits = 5'b01110; //O
        {5'd10, 3'd1}: bits = 5'b10001; //O
        {5'd10, 3'd2}: bits = 5'b10001; //O
        {5'd10, 3'd3}: bits = 5'b10001; //O
        {5'd10, 3'd4}: bits = 5'b10001; //O
        {5'd10, 3'd5}: bits = 5'b10001; //O
        {5'd10, 3'd6}: bits = 5'b01110; //O
        {5'd11, 3'd0}: bits = 5'b11110; //P
        {5'd11, 3'd1}: bits = 5'b10001; //P
        {5'd11, 3'd2}: bits = 5'b10001; //P
        {5'd11, 3'd3}: bits = 5'b11110; //P
        {5'd11, 3'd4}: bits = 5'b10000; //P
        {5'd11, 3'd5}: bits = 5'b10000; //P
        {5'd11, 3'd6}: bits = 5'b10000; //P
        {5'd12, 3'd0}: bits = 5'b11110; //R
        {5'd12, 3'd1}: bits = 5'b10001; //R
        {5'd12, 3'd2}: bits = 5'b10001; //R
        {5'd12, 3'd3}: bits = 5'b11110; //R
        {5'd12, 3'd4}: bits = 5'b10100; //R
        {5'd12, 3'd5}: bits = 5'b10010; //R
        {5'd12, 3'd6}: bits = 5'b10001; //R
        {5'd13, 3'd0}: bits = 5'b01111; //S
        {5'd13, 3'd1}: bits = 5'b10000; //S
        {5'd13, 3'd2}: bits = 5'b10000; //S
        {5'd13, 3'd3}: bits = 5'b01110; //S
        {5'd13, 3'd4}: bits = 5'b00001; //S
        {5'd13, 3'd5}: bits = 5'b00001; //S
        {5'd13, 3'd6}: bits = 5'b11110; //S
        {5'd14, 3'd0}: bits = 5'b11111; //T
        {5'd14, 3'd1}: bits = 5'b00100; //T
        {5'd14, 3'd2}: bits = 5'b00100; //T
        {5'd14, 3'd3}: bits = 5'b00100; //T
        {5'd14, 3'd4}: bits = 5'b00100; //T
        {5'd14, 3'd5}: bits = 5'b00100; //T
        {5'd14, 3'd6}: bits = 5'b00100; //T
        {5'd15, 3'd0}: bits = 5'b10001; //U
        {5'd15, 3'd1}: bits = 5'b10001; //U
        {5'd15, 3'd2}: bits = 5'b10001; //U
        {5'd15, 3'd3}: bits = 5'b10001; //U
        {5'd15, 3'd4}: bits = 5'b10001; //U
        {5'd15, 3'd5}: bits = 5'b10001; //U
        {5'd15, 3'd6}: bits = 5'b01110; //U
        {5'd16, 3'd0}: bits = 5'b10001; //V
        {5'd16, 3'd1}: bits = 5'b10001; //V
        {5'd16, 3'd2}: bits = 5'b10001; //V
        {5'd16, 3'd3}: bits = 5'b10001; //V
        {5'd16, 3'd4}: bits = 5'b10001; //V
        {5'd16, 3'd5}: bits = 5'b01010; //V
        {5'd16, 3'd6}: bits = 5'b00100; //V
        {5'd17, 3'd0}: bits = 5'b10001; //W
        {5'd17, 3'd1}: bits = 5'b10001; //W
        {5'd17, 3'd2}: bits = 5'b10001; //W
        {5'd17, 3'd3}: bits = 5'b10101; //W
        {5'd17, 3'd4}: bits = 5'b10101; //W
        {5'd17, 3'd5}: bits = 5'b10101; //W
        {5'd17, 3'd6}: bits = 5'b01010; //W
        {5'd18, 3'd0}: bits = 5'b10001; //Y
        {5'd18, 3'd1}: bits = 5'b10001; //Y
        {5'd18, 3'd2}: bits = 5'b01010; //Y
        {5'd18, 3'd3}: bits = 5'b00100; //Y
        {5'd18, 3'd4}: bits = 5'b00100; //Y
        {5'd18, 3'd5}: bits = 5'b00100; //Y
        {5'd18, 3'd6}: bits = 5'b00100; //Y
        default: bits = 5'b00000;
    endcase
end

assign ink = in_text && (cx < 4'd15) && bits[3'd4 - col];
assign in_box = (msg != 4'd0) && (x + 9'd8 >= x0) && (x < x0 + {1'b0, len, 4'b0000} + 9'd8) && (y >= TOP - 8'd8) && (y < TOP + 8'd29);

endmodule
