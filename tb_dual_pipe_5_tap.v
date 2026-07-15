`timescale 1ns/1ps

// ============================================================
//  Testbench : dual_pipe_5_tap
//  Dual-edge clocked 5-tap FIR  h=[1,1,1,1,1]
//
//  Dual-edge pipeline schedule (clock = 4 ns, half = 2 ns):
//
//  x_n driven #1 after NEGEDGE  →  stable before next POSEDGE
//
//  [POSEDGE]  5-stage posedge delay chain fills:
//               con0=x[n], con1=x[n-1], con2=x[n-2], con3=x[n-3], con4=x[n-4]
//             Combinational adders settle (post-posedge values):
//               inter0 = x_n  + con4  =  x[n]+x[n-4]    taps 0,4
//               inter1 = con1 + con3  =  x[n-1]+x[n-3]  taps 1,3
//               con2 forwarded        =  x[n-2]           tap  2
//
//  [NEGEDGE]  dffn0-2 (d_n_4) capture adder outputs
//             Multipliers combinational
//
//  [POSEDGE]  dfp8_0-2 register products
//             add3 + dfp8_3 capture partial sum (same posedge, non-blocking)
//             add4 combinational: add8_inter00 + prod22
//
//  [NEGEDGE]  dfp8_5 (d_n_8) registers add4 output → y_n
//
//  Pipeline latency after delay-chain fill: 2 negedge cycles.
//  Delay chain fills after 5 negedge-driven inputs.
//  First valid y_n: cycle 7.
//
//  TB drives x_n #1 after negedge (posedge DFFs see stable value).
//  TB samples y_n at the same point (#1 after negedge = just after dfp8_5 settled).
//
//  Golden: fir_pipe(5-deep) + golden_pipe(2-deep delay) → golden_out
// ============================================================

`include "dual_pipe_5_tap.v"

module tb_dual_pipe_5_tap;

    reg        clk;
    reg        rst_n;
    reg  [3:0] x_n;
    wire [7:0] y_n;
    wire       add_overflow;
    wire       mul_overflow;

    dual_pipe_5_tap dut (
        .clk(clk), .rst_n(rst_n), .x_n(x_n),
        .y_n(y_n), .add_overflow(add_overflow), .mul_overflow(mul_overflow)
    );

    // Clock: 4 ns period.  Posedge at t=2,6,10,...  Negedge at t=4,8,12,...
    initial clk = 0;
    always #2 clk = ~clk;

    reg [3:0] stim [0:20];
    integer   i, cycle_count, pass_count, fail_count;

    reg [3:0] fir_pipe    [0:4];
    reg [7:0] fir_sum;
    reg [7:0] golden_pipe [0:2];   // 2-deep: golden_pipe[2] = y_n expected value
    wire [7:0] golden_out;
    assign golden_out = golden_pipe[2];

    initial begin
        $dumpfile("tb_dual_pipe_5_tap.vcd");
        $dumpvars(0, tb_dual_pipe_5_tap);
    end

    initial begin
        stim[0]=0; stim[1]=1; stim[2]=2;  stim[3]=3;  stim[4]=4;
        stim[5]=5; stim[6]=6; stim[7]=7;  stim[8]=7;  stim[9]=6;
        stim[10]=5; stim[11]=4; stim[12]=3; stim[13]=2; stim[14]=1;
        stim[15]=0; stim[16]=0; stim[17]=0; stim[18]=0; stim[19]=0;
        stim[20]=0;

        cycle_count=0; pass_count=0; fail_count=0;
        for (i=0; i<5; i=i+1) fir_pipe[i]   = 0;
        for (i=0; i<3; i=i+1) golden_pipe[i] = 0;
    end

    initial begin
        $display("==========================================================");
        $display(" TB : dual_pipe_5_tap  Dual-Edge Verification");
        $display(" FIR h=[1,1,1,1,1]  clk=4ns  First valid output: cycle 7");
        $display("==========================================================");
        $display("Time  | Cyc | x_n | y_n | golden | add_ovf | mul_ovf | STATUS");
        $display("------|-----|-----|-----|--------|---------|---------|-------");

        // Reset: hold for 2 negedge cycles, release #1 after second
        rst_n = 0;
        x_n   = 0;
        @(negedge clk);
        @(negedge clk);
        #1 rst_n = 1;

        // Drive loop — negedge-based
        for (i = 0; i < 21; i = i + 1) begin
            @(negedge clk);
            #1;   // #1 past negedge: dfp8_5 has just updated y_n, x_n safe to drive

            x_n = stim[i];
            cycle_count = cycle_count + 1;

            // Golden FIR shift
            fir_pipe[4]=fir_pipe[3]; fir_pipe[3]=fir_pipe[2];
            fir_pipe[2]=fir_pipe[1]; fir_pipe[1]=fir_pipe[0];
            fir_pipe[0]=stim[i];
            fir_sum = fir_pipe[0]+fir_pipe[1]+fir_pipe[2]+fir_pipe[3]+fir_pipe[4];

            // 2-cycle golden delay
            golden_pipe[2]=golden_pipe[1];
            golden_pipe[1]=golden_pipe[0];
            golden_pipe[0]=fir_sum;

            if (cycle_count < 7) begin
                $display("%4t ns| %2d  |  %1d  |  %3d|  %3d   |    %b    |    %b    | FILLING",
                         $time, cycle_count, x_n, y_n, golden_out,
                         add_overflow, mul_overflow);
            end else begin
                if (y_n===golden_out && add_overflow===0 &&
                    mul_overflow===0  && ^y_n!==1'bx) begin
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

        $display("\n==========================================================");
        $display(" RESULTS : %0d PASS  |  %0d FAIL", pass_count, fail_count);
        if (fail_count == 0) $display(" ALL CHECKS PASSED");
        else                 $display(" FAILURES DETECTED — open tb_dual_pipe_5_tap.vcd");
        $display("==========================================================");
        $finish;
    end

    always @(posedge add_overflow)
        $display("[WATCHDOG] add_overflow at %0t ns!", $time);
    always @(posedge mul_overflow)
        $display("[WATCHDOG] mul_overflow at %0t ns!", $time);
    always @(y_n)
        if (^y_n===1'bx && rst_n===1'b1)
            $display("[WATCHDOG] X/Z on y_n at %0t ns!", $time);

endmodule