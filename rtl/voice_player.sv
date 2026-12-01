// Plays up to 6 recorded words in a row, like an umpire calling the score.
// seq holds 6 word numbers (slot 0 in seq[3:0]), 15 = end. go starts a new call.
// Runs on the codec clock: sample_tick is 48 kHz, the words are 8 kHz, so it steps every 6th sample.
module voice_player #(
    parameter integer GAP=640 // 80 ms of silence between words
)(
    input logic clk, reset, sample_tick, go,
    input logic [23:0] seq,
    output logic signed [15:0] voice
);
    logic [23:0] q_seq;
    logic [2:0] slot, div;
    logic [15:0] addr, stop;
    logic [11:0] gap_cnt;
    logic playing, in_gap;
    logic [7:0] data;
    logic [3:0] first_word, next_word;
    logic [15:0] first_start, first_len, next_start, next_len;

    voice_rom rom(.clk(clk), .addr(addr), .q(data));
    always_comb begin
        first_word = seq[3:0];
        case (slot)
            3'd0: next_word = q_seq[7:4];
            3'd1: next_word = q_seq[11:8];
            3'd2: next_word = q_seq[15:12];
            3'd3: next_word = q_seq[19:16];
            3'd4: next_word = q_seq[23:20];
            default: next_word = 4'd15;
        endcase
    end
    voice_table t_first(.word(first_word), .start(first_start), .len(first_len));
    voice_table t_next(.word(next_word), .start(next_start), .len(next_len));

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            q_seq<=24'hFFFFFF; slot<=0; div<=0; addr<=0; stop<=0; gap_cnt<=0;
            playing<=0; in_gap<=0; voice<=0;
        end else if (go) begin
            // a new call replaces the old one
            q_seq<=seq; slot<=0; div<=0; gap_cnt<=0; in_gap<=0; voice<=0;
            playing<=(first_word != 4'd15);
            addr<=first_start; stop<=first_start + first_len;
        end else if (sample_tick) begin
            if (div==3'd5) begin
                div<=0;
                if (playing) begin
                    if (!in_gap) begin
                        if (addr==stop) begin in_gap<=1; gap_cnt<=0; voice<=0; end
                        else begin
                            voice<=$signed(data) <<< 7; // 4x louder than before, 8 bit sample up to about +-15500
                            addr<=addr+16'd1;
                        end
                    end else if (gap_cnt==GAP-1) begin
                        // next word, or stop at the end mark
                        if (slot==3'd5 || next_word==4'd15) playing<=0;
                        else begin
                            slot<=slot+3'd1; in_gap<=0;
                            addr<=next_start; stop<=next_start + next_len;
                        end
                    end else gap_cnt<=gap_cnt+12'd1;
                end else voice<=0;
            end else div<=div+3'd1;
        end
    end
endmodule
