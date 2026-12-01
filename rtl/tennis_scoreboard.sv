// 3x5 pixel font, doubled for the live values. No score calculation here.
module tennis_scoreboard(
    input logic [8:0] x,
    input logic [7:0] y,
    input logic [3:0] pts_p,pts_o,games_p,games_o,
    input logic [1:0] sets_p,sets_o,
    input logic tiebreak,
    output logic ink
);
    // Symbols 0..9 digits, 10 A,11 D,12 P,13 O,14 G,15 S,16 blank,17 T,18 B,19 dash.
    function automatic logic [14:0] glyph(input logic [4:0] symbol);
        begin
            glyph=15'b000_000_000_000_000;
            if (symbol==0) glyph=15'b111_101_101_101_111;
            else if (symbol==1) glyph=15'b010_110_010_010_111;
            else if (symbol==2) glyph=15'b111_001_111_100_111;
            else if (symbol==3) glyph=15'b111_001_111_001_111;
            else if (symbol==4) glyph=15'b101_101_111_001_001;
            else if (symbol==5) glyph=15'b111_100_111_001_111;
            else if (symbol==6) glyph=15'b111_100_111_101_111;
            else if (symbol==7) glyph=15'b111_001_010_010_010;
            else if (symbol==8) glyph=15'b111_101_111_101_111;
            else if (symbol==9) glyph=15'b111_101_111_001_111;
            else if (symbol==10) glyph=15'b010_101_111_101_101;
            else if (symbol==11) glyph=15'b110_101_101_101_110;
            else if (symbol==12) glyph=15'b111_101_111_100_100;
            else if (symbol==13) glyph=15'b111_101_101_101_111;
            else if (symbol==14) glyph=15'b111_100_101_101_111;
            else if (symbol==15) glyph=15'b111_100_111_001_111;
            else if (symbol==17) glyph=15'b111_010_010_010_010;
            else if (symbol==18) glyph=15'b110_101_110_101_110;
            else if (symbol==19) glyph=15'b000_000_111_000_000;
        end
    endfunction
    function automatic logic pixel(input logic [8:0] px,input logic [7:0] py,
        input integer gx,gy,scale,input logic [4:0] symbol);
        integer dx,dy,index;
        logic [14:0] bits15;
        begin
            pixel=0; dx=int'(px)-gx; dy=int'(py)-gy; index=0;
            bits15=glyph(symbol);
            if (dx>=0 && dx<3*scale && dy>=0 && dy<5*scale) begin
                index=14-(dy/scale)*3-(dx/scale);
                pixel=bits15[index];
            end
        end
    endfunction
    function automatic logic [4:0] tens(input logic [3:0] n);
        begin if (n>=10) tens=1; else tens=16; end
    endfunction
    function automatic logic [4:0] ones(input logic [3:0] n);
        begin if (n>=10) ones={1'b0,n}-5'd10; else ones={1'b0,n}; end
    endfunction
    function automatic logic [4:0] point_first(input logic [3:0] n,input logic tb);
        begin
            point_first=19;
            if (tb) point_first=tens(n);
            else if (n==0) point_first=16;
            else if (n==1) point_first=1;
            else if (n==2) point_first=3;
            else if (n==3) point_first=4;
            else if (n==4) point_first=10;
        end
    endfunction
    function automatic logic [4:0] point_last(input logic [3:0] n,input logic tb);
        begin
            point_last=19;
            if (tb) point_last=ones(n);
            else if (n==0 || n==2 || n==3) point_last=0;
            else if (n==1) point_last=5;
            else if (n==4) point_last=11;
        end
    endfunction
    always_comb begin
        ink=0;
        if (y<25) begin
            ink=
                pixel(x,y,8,11,2,12) | pixel(x,y,168,11,2,13) |
                pixel(x,y,32,2,1,12) | pixel(x,y,36,2,1,17) | pixel(x,y,40,2,1,15) |
                pixel(x,y,88,2,1,14) | pixel(x,y,128,2,1,15) |
                pixel(x,y,192,2,1,12) | pixel(x,y,196,2,1,17) | pixel(x,y,200,2,1,15) |
                pixel(x,y,248,2,1,14) | pixel(x,y,288,2,1,15) |
                pixel(x,y,32,11,2,point_first(pts_p,tiebreak)) |
                pixel(x,y,40,11,2,point_last(pts_p,tiebreak)) |
                pixel(x,y,192,11,2,point_first(pts_o,tiebreak)) |
                pixel(x,y,200,11,2,point_last(pts_o,tiebreak)) |
                pixel(x,y,88,11,2,tens(games_p)) | pixel(x,y,96,11,2,ones(games_p)) |
                pixel(x,y,248,11,2,tens(games_o)) | pixel(x,y,256,11,2,ones(games_o)) |
                pixel(x,y,128,11,2,{3'b000,sets_p}) |
                pixel(x,y,288,11,2,{3'b000,sets_o});
            if (tiebreak) ink=ink | pixel(x,y,149,2,1,17) | pixel(x,y,153,2,1,18);
        end
    end
endmodule
