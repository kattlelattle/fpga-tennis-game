`timescale 1ns/1ps

// testbench for the hit window, checks the edges of the window and the 3 zones
module tb_hit_window;

parameter OPEN = 60;
parameter LEN = 24;
parameter CLOSE = OPEN + LEN;

reg clk = 0;
reg reset = 1;
reg tick = 0;
reg start = 0;
reg swing = 0;
wire active, in_window, hit, miss;
wire [1:0] zone;

hit_window #(.OPEN(OPEN), .LEN(LEN)) dut (
    .clk(clk),
    .reset(reset),
    .tick(tick),
    .start(start),
    .swing(swing),
    .active(active),
    .in_window(in_window),
    .hit(hit),
    .miss(miss),
    .zone(zone)
);

always #10 clk = ~clk;

// one tick every 4 clocks
reg [1:0] tdiv = 0;

always @(posedge clk) begin
    tdiv <= tdiv + 1;
    tick <= (tdiv == 2'd2);
end

// count hits and misses
integer n_hit = 0;
integer n_miss = 0;
reg [1:0] last_zone = 0;

always @(posedge clk) begin
    if (hit) begin
        n_hit <= n_hit + 1;
        last_zone <= zone;
    end
    if (miss) n_miss <= n_miss + 1;
end

integer errors = 0;

// starts the window, swings after swing_tick ticks (-1 = never swing), then checks what happened
task trial(input integer swing_tick, input integer exp_hit, input integer exp_zone, input [255:0] name);
    integer k, h0, m0;
    begin
        h0 = n_hit;
        m0 = n_miss;
        @(negedge clk);
        start = 1;
        @(negedge clk);
        start = 0;
        if (swing_tick < 0) begin
            repeat ((CLOSE + 3) * 4 + 8) @(posedge clk);
        end
        else begin
            k = 0;
            while (k < swing_tick) begin
                @(posedge clk);
                if (tick) k = k + 1;
            end
            @(negedge clk);
            swing = 1;
            @(negedge clk);
            swing = 0;
            repeat (24) @(posedge clk);
        end
        if (exp_hit) begin
            if (n_hit == h0 + 1 && n_miss == m0 && last_zone == exp_zone && !active)
                $display("ok %0s: hit, zone %0d", name, last_zone);
            else begin
                errors = errors + 1;
                $display("FAIL %0s: hits+%0d miss+%0d zone %0d (wanted a hit in zone %0d)", name, n_hit - h0, n_miss - m0, last_zone, exp_zone);
            end
        end
        else begin
            if (n_hit == h0 && n_miss == m0 + 1 && !active)
                $display("ok %0s: miss", name);
            else begin
                errors = errors + 1;
                $display("FAIL %0s: hits+%0d miss+%0d (wanted exactly one miss)", name, n_hit - h0, n_miss - m0);
            end
        end
    end
endtask

integer h0, m0;
integer k, seen_open;
reg ok_before, bad_after;

initial begin
    repeat (4) @(posedge clk);
    reset = 0;
    repeat (4) @(posedge clk);

    trial(0, 0, 0, "swing right away, too early");
    trial(OPEN - 1, 0, 0, "swing 1 tick before the window");
    trial(OPEN, 1, 0, "first tick of the window");
    trial(OPEN + 7, 1, 0, "last tick of early zone");
    trial(OPEN + 8, 1, 1, "first tick of middle zone");
    trial(OPEN + 15, 1, 1, "last tick of middle zone");
    trial(OPEN + 16, 1, 2, "first tick of late zone");
    trial(CLOSE - 1, 1, 2, "last tick of the window");
    trial(CLOSE, 0, 0, "swing 1 tick too late");
    trial(-1, 0, 0, "no swing, timeout");

    // swing with no ball coming should do nothing
    h0 = n_hit;
    m0 = n_miss;
    @(negedge clk);
    swing = 1;
    @(negedge clk);
    swing = 0;
    repeat (8) @(posedge clk);
    if (n_hit == h0 && n_miss == m0)
        $display("ok swing while idle ignored");
    else begin
        errors = errors + 1;
        $display("FAIL swing while idle did something");
    end

    // in_window should be high for exactly LEN ticks
    seen_open = 0;
    ok_before = 1;
    bad_after = 0;
    @(negedge clk);
    start = 1;
    @(negedge clk);
    start = 0;
    k = 0;
    while (k < CLOSE + 2) begin
        @(posedge clk);
        if (tick) begin
            k = k + 1;
            #1;
            if (k < OPEN && in_window) ok_before = 0;
            if (k >= OPEN && k < CLOSE && in_window) seen_open = seen_open + 1;
            if (k >= CLOSE && in_window) bad_after = 1;
        end
    end
    if (seen_open == LEN && ok_before && !bad_after)
        $display("ok in_window is high for %0d ticks", seen_open);
    else begin
        errors = errors + 1;
        $display("FAIL in_window: open ticks %0d, before ok %0d, after bad %0d", seen_open, ok_before, bad_after);
    end

    if (errors == 0)
        $display("tb_hit_window: PASS");
    else
        $display("tb_hit_window: FAIL (%0d errors)", errors);
    $stop;
end

endmodule
