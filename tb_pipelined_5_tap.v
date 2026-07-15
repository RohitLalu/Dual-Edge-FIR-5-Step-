`timescale 1ns/1ps

// ============================================================
//  Testbench : pipelined_5_tap
//
//  Pipeline structure (posedge clocked throughout):
//
//  x_n ──► [dffp0-3: delay chain, 4 stages] ──► con0..con3
//              │
//              ▼ (combinational adders see PRE-edge DFF values)
//          add0: inter0  = x_n   + con3   ← taps x[n], x[n-4]
//          add1: inter1  = con0  + con2   ← taps x[n-1], x[n-3]
//          con1 forwarded                 ← tap  x[n-2]
//              │
//              ▼ [dffp4,5,6 : S2 - adder output registers]
//          mul0,1,2  (combinational multipliers, h=1)
//              │
//              ▼ [dfp8_0,1,2 : S3 - product registers]  add3 also runs here
//          add3: add8_inter0 = prod0 + prod1   (combinational, S3 timing)
//              │
//              ▼ [dfp8_3, dfp8_4 : S4 - add-tree + extra prod2 alignment reg]
//          add4: add8_inter1 = add8_inter00 + prod_inter222  (combinational)
//              │
//              ▼ [dfp8_5 : S5 - output register → y_n]
//
//  Total pipeline stages beyond delay chain: S2 + S3 + S4 + S5 = 4
//  Delay chain fill: 4 cycles
//  First valid y_n: cycle 9  (4+4+1 where +1 is the first input cycle)
//
//  Golden model:
//    The FIR sum (x[n]+x[n-1]+x[n-2]+x[n-3]+x[n-4]) is computed at the
//    adder stage and takes 4 more register stages to reach y_n.
//    So at output cycle C, y_n reflects the FIR sum of inputs from cycle C-4.
//    A 4-deep golden delay pipe tracks this correctly.
//
//  Checks:
//    1. y_n matches delayed golden FIR sum (from cycle 9 onwards)
//    2. add_overflow == 0 for x_n in [0..7]
//    3. mul_overflow == 0 for x_n in [0..7]
//    4. No X/Z on y_n while out of reset
// ============================================================

`include "pipelined_5_tap.v"

module tb_pipelined_5_tap;

    // ── DUT signals ─────────────────────────────────────────
    reg        clk;
    reg        rst_n;
    reg  [3:0] x_n;
    wire [7:0] y_n;
    wire       add_overflow;
    wire       mul_overflow;

    // ── DUT instantiation ────────────────────────────────────
    pipelined_5_tap dut (
        .clk          (clk),
        .rst_n        (rst_n),
        .x_n          (x_n),
        .y_n          (y_n),
        .add_overflow (add_overflow),
        .mul_overflow (mul_overflow)
    );

    // ── Clock : 6 ns period (posedge-only pipeline, shorter than 4ns was max
    //    for non-pipelined; pipelining allows shorter critical path) ─────────
    initial clk = 0;
    always #2 clk = ~clk;

    // ── Stimulus ─────────────────────────────────────────────
    reg [3:0] stim [0:20];   // 16 data + 5 flush zeros
    integer   i;
    integer   cycle_count;
    integer   pass_count;
    integer   fail_count;

    // ── Golden model ─────────────────────────────────────────
    // fir_pipe: rolling window of last 5 inputs applied
    // golden_pipe: 4-deep shift register that delays the FIR sum by 4 cycles
    //   to match the pipeline's 4 post-adder register stages (S2..S5)
    reg [3:0] fir_pipe    [0:4];   // fir_pipe[0]=current x_n
    reg [7:0] fir_sum;             // FIR sum this cycle (what adder stage computes)
    reg [7:0] golden_pipe [0:3];   // 4-cycle delay to match pipeline depth
    wire [7:0] golden_out;
    assign golden_out = golden_pipe[3];  // output of the delay = what y_n should be

    // ── VCD dump ─────────────────────────────────────────────
    initial begin
        $dumpfile("tb_pipelined_5_tap.vcd");
        $dumpvars(0, tb_pipelined_5_tap);
    end

    // ── Initialise stimulus ───────────────────────────────────
    initial begin
        // Ramp 0→7 then 7→0 for data, then 5 flush zeros
        stim[0]  = 4'd0;  stim[1]  = 4'd1;  stim[2]  = 4'd2;  stim[3]  = 4'd3;
        stim[4]  = 4'd4;  stim[5]  = 4'd5;  stim[6]  = 4'd6;  stim[7]  = 4'd7;
        stim[8]  = 4'd7;  stim[9]  = 4'd6;  stim[10] = 4'd5;  stim[11] = 4'd4;
        stim[12] = 4'd3;  stim[13] = 4'd2;  stim[14] = 4'd1;  stim[15] = 4'd0;
        stim[16] = 4'd0;  stim[17] = 4'd0;  stim[18] = 4'd0;  stim[19] = 4'd0;
        stim[20] = 4'd0;

        cycle_count = 0;
        pass_count  = 0;
        fail_count  = 0;

        for (i = 0; i < 5; i = i + 1) fir_pipe[i]    = 4'd0;
        for (i = 0; i < 4; i = i + 1) golden_pipe[i]  = 8'd0;
    end

    // ── Main test sequence ────────────────────────────────────
    initial begin
        $display("==========================================================");
        $display(" TB : pipelined_5_tap  Posedge Pipeline Verification");
        $display(" FIR h=[1,1,1,1,1]  Pipeline depth=8  Valid from cycle 9");
        $display("==========================================================");
        $display("Time  | Cyc | x_n | y_n | golden | add_ovf | mul_ovf | STATUS");
        $display("------|-----|-----|-----|--------|---------|---------|-------");

        // ── Reset: hold for 2 full clocks ────────────────────
        rst_n = 0;
        x_n   = 4'd0;
        repeat(2) @(posedge clk);
        #1 rst_n = 1;

        // ── Drive phase: 16 data + 5 flush cycles ────────────
        for (i = 0; i < 21; i = i + 1) begin

            @(posedge clk);
            #1;                        // let posedge capture x_n first, then update

            // Apply next input
            x_n = stim[i];
            cycle_count = cycle_count + 1;

            // ── Update golden FIR window (shift in current stim) ──
            fir_pipe[4] = fir_pipe[3];
            fir_pipe[3] = fir_pipe[2];
            fir_pipe[2] = fir_pipe[1];
            fir_pipe[1] = fir_pipe[0];
            fir_pipe[0] = stim[i];

            // FIR sum at the adder stage (what this input contributes)
            fir_sum = fir_pipe[0] + fir_pipe[1] + fir_pipe[2]
                    + fir_pipe[3] + fir_pipe[4];

            // Delay the FIR sum by 4 cycles to match pipeline stages S2..S5
            golden_pipe[3] = golden_pipe[2];
            golden_pipe[2] = golden_pipe[1];
            golden_pipe[1] = golden_pipe[0];
            golden_pipe[0] = fir_sum;

            // Wait for combinational settle — sample just before next posedge
            #4;

            // ── Classify and check ────────────────────────────
            if (cycle_count < 9) begin
                // Pipeline filling — no assertion, just log
                $display("%4t ns| %2d  |  %1d  |  %3d|  %3d   |    %b    |    %b    | FILLING",
                         $time, cycle_count, x_n, y_n, golden_out,
                         add_overflow, mul_overflow);

            end else begin
                if (y_n      === golden_out &&
                    add_overflow === 1'b0   &&
                    mul_overflow === 1'b0   &&
                    ^y_n     !== 1'bx) begin
                    $display("%4t ns| %2d  |  %1d  | %3d |  %3d   |    %b    |    %b    | PASS",
                             $time, cycle_count, x_n, y_n, golden_out,
                             add_overflow, mul_overflow);
                    pass_count = pass_count + 1;
                end else begin
                    $display("%4t ns| %2d  |  %1d  | %3d |  %3d   |    %b    |    %b    | FAIL ***",
                             $time, cycle_count, x_n, y_n, golden_out,
                             add_overflow, mul_overflow);
                    fail_count = fail_count + 1;
                end
            end
        end

        // ── Summary ──────────────────────────────────────────
        $display("\n==========================================================");
        $display(" RESULTS : %0d PASS  |  %0d FAIL", pass_count, fail_count);
        if (fail_count == 0)
            $display(" ALL CHECKS PASSED");
        else
            $display(" FAILURES DETECTED — open tb_pipelined_5_tap.vcd");
        $display("==========================================================");

        $finish;
    end

    // ── Overflow watchdogs ────────────────────────────────────
    always @(posedge add_overflow)
        $display("[WATCHDOG] add_overflow asserted at %0t ns!", $time);
    always @(posedge mul_overflow)
        $display("[WATCHDOG] mul_overflow asserted at %0t ns!", $time);

    // ── X/Z watchdog ─────────────────────────────────────────
    always @(y_n)
        if (^y_n === 1'bx && rst_n === 1'b1)
            $display("[WATCHDOG] X/Z on y_n at %0t ns!", $time);

endmodule