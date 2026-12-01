// A request starts one swing. Holding request does not repeat it.
// Phase changes only on tick, keeping the picture stable during each sweep.
module racket_swing #(
    parameter integer TICKS_PER_STAGE = 6
)(
    input logic clk, reset, tick, request,
    output logic [1:0] phase
);
    logic previous_request, pending;
    logic [31:0] stage_count;
    always_ff @(posedge clk) begin
        if (reset) begin
            phase <= 2'd0;
            previous_request <= 1'b0;
            pending <= 1'b0;
            stage_count <= 32'd0;
        end else begin
            previous_request <= request;
            if (phase == 2'd0) begin
                // Remember a short request until the next movement tick.
                if (request && !previous_request) pending <= 1'b1;
                if (tick && (pending || (request && !previous_request))) begin
                    phase <= 2'd1;
                    stage_count <= 32'd0;
                    pending <= 1'b0;
                end
            end else if (tick) begin
                if (stage_count == TICKS_PER_STAGE - 1) begin
                    stage_count <= 32'd0;
                    if (phase == 2'd1) phase <= 2'd2;
                    else if (phase == 2'd2) phase <= 2'd3;
                    else phase <= 2'd0;
                end else stage_count <= stage_count + 32'd1;
            end
        end
    end
endmodule
