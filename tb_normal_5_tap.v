`timescale 1ns/1ps

// ============================================================
//  Testbench : normal_5_tap  (5-tap FIR, h=[1,1,1,1,1])
//
//  Pipeline map (all combinational, registers are the DFFs):
//
//  Cycle N  : x_n arrives
//  Cycle N+1: con0 = x[N]          (dffp0 captures x_n)
//  Cycle N+4: con3 = x[N]          (dffp3 captures con2)
//
//  add0 : inter0 = x_n   + con3   (combinational off registers)
//  add1 : inter1 = con0  + con2   (combinational off registers)
//  mul0 : prod_inter0 = inter0 * h0
//  mul1 : prod_inter1 = inter1 * h1
//  mul2 : prod_inter2 = con1   * h2
//  add3 : add8_inter0 = prod0  + prod1
//  add4 : add8_inter1 = {0,carry0} + prod2
//  y_n  = add8_inter1
//
//  Because inter0/inter1/prod_inter0-2 are declared as 'reg'
//  (driven combinationally via assign/always), outputs settle
//  within one combinational delay after the clock edge that
//  updates the DFF chain.  We sample AFTER the clock edge.
//
//  Checks performed
//  ────────────────
//  1. Pipeline latency  : y_n is valid from cycle 5 onwards
//  2. Correct FIR value : y[n] = x[n] + x[n-1] + x[n-2]
//                               + x[n-3] + x[n-4]  (h all 1)
//  3. add_overflow == 0 for inputs 0..7
//  4. mul_overflow == 0 for inputs 0..7
//  5. No glitch/X/Z on y_n or overflow flags
// ============================================================

`include "normal_5_tap.v"

module tb_normal_5_tap;

    // ── DUT signals ─────────────────────────────────────────
    reg        clk;
    reg        rst_n;
    reg  [3:0] x_n;
    wire [7:0] y_n;
    wire       add_overflow;
    wire       mul_overflow;

    // ── DUT instantiation ───────────────────────────────────
    normal_5_tap dut (
        .clk          (clk),
        .rst_n        (rst_n),
        .x_n          (x_n),
        .y_n          (y_n),
        .add_overflow (add_overflow),
        .mul_overflow (mul_overflow)
    );

    // ── Clock : 4 ns period ─────────────────────────────────
    initial clk = 0;
    always #2 clk = ~clk;

    // ── Stimulus & result capture ────────────────────────────
    // Input sequence to apply (0-7 range, safe from overflow)
    reg [3:0] stim [0:15];
    integer   i;

    // Shift-register mirror of last 5 inputs for golden model
    reg [3:0] pipe [0:4];   // pipe[0]=x_n, pipe[1]=x[n-1]...
    reg [7:0] golden;
    integer   cycle_count;
    integer   pass_count;
    integer   fail_count;

    // VCD dump for waveform inspection
    initial begin
        $dumpfile("tb_normal_5_tap.vcd");
        $dumpvars(0, tb_normal_5_tap);
    end

    // ── Initialise stimulus ──────────────────────────────────
    initial begin
        // Safe inputs (0..7). h=[1,1,1,1,1], max sum = 5*7=35 < 255
        stim[0]  = 4'd0;
        stim[1]  = 4'd1;
        stim[2]  = 4'd2;
        stim[3]  = 4'd3;
        stim[4]  = 4'd4;
        stim[5]  = 4'd5;
        stim[6]  = 4'd6;
        stim[7]  = 4'd7;
        stim[8]  = 4'd7;
        stim[9]  = 4'd6;
        stim[10] = 4'd5;
        stim[11] = 4'd4;
        stim[12] = 4'd3;
        stim[13] = 4'd2;
        stim[14] = 4'd1;
        stim[15] = 4'd0;

        pass_count = 0;
        fail_count = 0;
        cycle_count = 0;

        // Initialise pipeline mirror
        for (i = 0; i < 5; i = i + 1)
            pipe[i] = 4'd0;
    end

    // ── Main test sequence ───────────────────────────────────
    initial begin
        $display("========================================");
        $display(" TB : normal_5_tap  Pipeline Verification");
        $display("========================================");
        $display("Time(ps) | Cycle | x_n | y_n | golden | add_ovf | mul_ovf | STATUS");
        $display("---------|-------|-----|-----|--------|---------|---------|-------");

        // ── Reset phase ──────────────────────────────────────
        rst_n = 0;
        x_n   = 4'd0;
        @(negedge clk);   // apply reset on negedge for clean capture
        @(negedge clk);
        rst_n = 1;

        // ── Drive inputs, sample outputs ─────────────────────
        // Input is applied just after the rising edge (negedge sampling
        // ensures combinational paths have settled before we read).
        for (i = 0; i < 16; i = i + 1) begin
            @(posedge clk);
            #1;                   // tiny delta so regs have updated
            x_n = stim[i];
            cycle_count = cycle_count + 1;

            // Update golden pipeline model
            pipe[4] = pipe[3];
            pipe[3] = pipe[2];
            pipe[2] = pipe[1];
            pipe[1] = pipe[0];
            pipe[0] = stim[i];

            // Golden output: sum of all 5 taps (h=1 each)
            golden = pipe[0] + pipe[1] + pipe[2] + pipe[3] + pipe[4];

            // Wait for combinational settle after clock edge
            #3;

            // Only check from cycle 5 onwards (pipeline filled)
            if (cycle_count >= 5) begin
                if (y_n === golden &&
                    add_overflow === 1'b0 &&
                    mul_overflow  === 1'b0 &&
                    ^y_n !== 1'bx) begin
                    $display("%0t ps  |  %2d   |  %1d  | %3d |  %3d   |    %b    |    %b    | PASS",
                             $time, cycle_count, x_n, y_n, golden,
                             add_overflow, mul_overflow);
                    pass_count = pass_count + 1;
                end else begin
                    $display("%0t ps  |  %2d   |  %1d  | %3d |  %3d   |    %b    |    %b    | FAIL ***",
                             $time, cycle_count, x_n, y_n, golden,
                             add_overflow, mul_overflow);
                    fail_count = fail_count + 1;
                end
            end else begin
                // Pipeline still filling — just log, no assertion
                $display("%0t ps  |  %2d   |  %1d  |  %3d|  %3d   |    %b    |    %b    | FILLING",
                         $time, cycle_count, x_n, y_n, golden,
                         add_overflow, mul_overflow);
            end
        end

        // ── Extra flush cycles to drain pipeline ─────────────
        $display("\n-- Flush phase (x_n=0) --");
        for (i = 0; i < 5; i = i + 1) begin
            @(posedge clk);
            #1;
            x_n = 4'd0;
            cycle_count = cycle_count + 1;

            pipe[4] = pipe[3];
            pipe[3] = pipe[2];
            pipe[2] = pipe[1];
            pipe[1] = pipe[0];
            pipe[0] = 4'd0;
            golden = pipe[0] + pipe[1] + pipe[2] + pipe[3] + pipe[4];

            #3;
            if (y_n === golden &&
                add_overflow === 1'b0 &&
                mul_overflow  === 1'b0) begin
                $display("%0t ps  |  %2d   |  %1d  | %3d |  %3d   |    %b    |    %b    | PASS",
                         $time, cycle_count, x_n, y_n, golden,
                         add_overflow, mul_overflow);
                pass_count = pass_count + 1;
            end else begin
                $display("%0t ps  |  %2d   |  %1d  | %3d |  %3d   |    %b    |    %b    | FAIL ***",
                         $time, cycle_count, x_n, y_n, golden,
                         add_overflow, mul_overflow);
                fail_count = fail_count + 1;
            end
        end

        // ── Summary ──────────────────────────────────────────
        $display("\n========================================");
        $display(" RESULTS : %0d PASS  |  %0d FAIL", pass_count, fail_count);
        if (fail_count == 0)
            $display(" ALL CHECKS PASSED");
        else
            $display(" FAILURES DETECTED - check waveform tb_normal_5_tap.vcd");
        $display("========================================");

        $finish;
    end

    // ── Overflow watchdog (fires any time during sim) ────────
    always @(posedge add_overflow) begin
        $display("[WATCHDOG] add_overflow asserted at %0t ps!", $time);
    end
    always @(posedge mul_overflow) begin
        $display("[WATCHDOG] mul_overflow asserted at %0t ps!", $time);
    end

    // ── X/Z watchdog on output ───────────────────────────────
    always @(y_n) begin
        if (^y_n === 1'bx && rst_n === 1'b1)
            $display("[WATCHDOG] X/Z detected on y_n at %0t ps!", $time);
    end

endmodule