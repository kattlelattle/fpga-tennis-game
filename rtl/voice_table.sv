// where each recorded word starts in voice_rom.mif and how many 8 kHz samples it has (made by tools/make_voice.py)
// 0 love, 1 fifteen, 2 thirty, 3 forty, 4 deuce, 5 advantage, 6 game, 7 set, 8 and, 9 match,
// 10 first, 11 second, 12 all, 13 human, 14 computer, 15 = end of the call
module voice_table(input logic [3:0] word, output logic [15:0] start, output logic [15:0] len);
    always_comb begin
        case (word)
            4'd0: begin start = 16'd0; len = 16'd4023; end // love
            4'd1: begin start = 16'd4023; len = 16'd5594; end // fifteen
            4'd2: begin start = 16'd9617; len = 16'd3974; end // thirty
            4'd3: begin start = 16'd13591; len = 16'd3625; end // forty
            4'd4: begin start = 16'd17216; len = 16'd2267; end // deuce
            4'd5: begin start = 16'd19483; len = 16'd6308; end // advantage
            4'd6: begin start = 16'd25791; len = 16'd3910; end // game
            4'd7: begin start = 16'd29701; len = 16'd2916; end // set
            4'd8: begin start = 16'd32617; len = 16'd4238; end // and
            4'd9: begin start = 16'd36855; len = 16'd2560; end // match
            4'd10: begin start = 16'd39415; len = 16'd2863; end // first
            4'd11: begin start = 16'd42278; len = 16'd4933; end // second
            4'd12: begin start = 16'd47211; len = 16'd2908; end // all
            4'd13: begin start = 16'd50119; len = 16'd4729; end // human
            4'd14: begin start = 16'd54848; len = 16'd4611; end // computer
            default: begin start = 16'd0; len = 16'd0; end
        endcase
    end
endmodule
