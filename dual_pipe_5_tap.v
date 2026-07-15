// `include "adder_8bit.v"
// `include "adder_4bit.v"
// `include "d_n_4.v"
// `include "d_p_4.v"
// `include "d_n_8.v"
// `include "d_p_8.v"
// `include "multiplier.v"

// module dual_pipe_5_tap (
//     input clk,
//     input rst_n,
//     input [3:0] x_n,
//     output [7:0] y_n,
//     output add_overflow,
//     output mul_overflow
//   );
//   //parameter h_n is already defined as per system
//   reg [3:0] h0,h1,h2; //h0=h4,h1=h3
//   initial
//   begin
//     h0<=4'b0001;
//     h1<=4'b0001;
//     h2<=4'b0001;
//   end

//   wire [3:0] con0,con1,con2,con3;
//   d_p_4 dffp0(clk,rst_n,x_n,con0);
//   d_p_4 dffp1(clk,rst_n,con0,con1);
//   d_p_4 dffp2(clk,rst_n,con1,con2);
//   d_p_4 dffp3(clk,rst_n,con2,con3);

//   wire [3:0] inter0,inter1;
//   wire car0,car1;
//   wire [3:0] inter00,inter11,con11;
//   wire car00,car11;

//   adder_4 add0(x_n,con3,inter0,car0);
//   adder_4 add1(con0,con2,inter1,car1);

//   d_n_4 dffp4(clk,rst_n,inter0,inter00); //sum1
//   d_n_4 dffp5(clk,rst_n,inter1,inter11); //sum2
//   d_n_4 dffp6(clk,rst_n,con1,con11); //con1 x[n-2]

//   dff_pos dfp0(clk,rst_n,car0,car00);
//   dff_pos dfp1(clk,rst_n,car1,car11);

//   //assign add_overflow=car0|car1;
//   //see down

//   wire [7:0] prod_inter0,prod_inter1,prod_inter2;
//   wire [7:0] prod_inter00,prod_inter11,prod_inter22;

//   multiplier mul0(inter00,h0,prod_inter0);
//   multiplier mul1(inter11,h1,prod_inter1);
//   multiplier mul2(con11,h2,prod_inter2);

//   d_p_8 dfp8_0(clk,rst_n,prod_inter0,prod_inter00); //h0*(x[n]+x[n-4]) reg
//   d_p_8 dfp8_1(clk,rst_n,prod_inter1,prod_inter11); //h1*(x[n-1]+x[n-3]) reg
//   d_p_8 dfp8_2(clk,rst_n,prod_inter2,prod_inter22); //h2*(x[n-2]) reg

//   assign mul_overflow = prod_inter00[7]|prod_inter11[7]| prod_inter22[7];

//   wire [7:0] add8_inter0,add8_inter1;
//   wire add8_car0,add8_car1;
//   wire [7:0] add8_inter00,add8_inter11;
//   wire add8_car00,add8_car11;
//   // wire [7:0] prod_inter222;

//   adder_8 add3(prod_inter0,prod_inter1,add8_inter0,add8_car0);
//   d_p_8 dfp8_3(clk,rst_n,add8_inter0,add8_inter00);
//   // d_p_8 dfp8_4(clk,rst_n,prod_inter22,prod_inter222); //second reg for matched timing and sync
//   dff_pos dfp2(clk,rst_n,add8_car0,add8_car00);
//   dff_pos dfp3(clk,rst_n,add8_car1,add8_car11);

//   // adder_8 add4(add8_inter00,prod_inter222,add8_inter1,add8_car1);
//   adder_8 add4(add8_inter00,prod_inter22,add8_inter1,add8_car1);

//   d_n_8 dfp8_5(clk,rst_n,add8_inter1,add8_inter11);

//   assign add_overflow=car00|car11|add8_car00|add8_car11;
//   assign y_n = add8_inter11;

// endmodule


`include "adder_8bit.v"
`include "adder_4bit.v"
`include "d_n_4.v"
`include "d_p_4.v"
`include "d_n_8.v"
`include "d_p_8.v"
`include "multiplier.v"

// ============================================================
//  dual_pipe_5_tap  —  dual-edge clocked 5-tap FIR
//  h = [1, 1, 1, 1, 1]
//
//  Dual-edge pipeline schedule (half-clock = 2 ns, clock = 4 ns):
//
//  x_n driven #1 after negedge  →  stable before next posedge
//
//  [POSEDGE]  dffp0-4 (posedge chain, 5 stages)
//               con0 = x[n]         (just captured)
//               con1 = x[n-1]
//               con2 = x[n-2]
//               con3 = x[n-3]
//               con4 = x[n-4]
//             Combinational adders settle using POST-posedge values:
//               inter0 = x_n  + con4  =  x[n] + x[n-4]   taps 0, 4
//               inter1 = con1 + con3  =  x[n-1]+x[n-3]   taps 1, 3
//               con2   forwarded      =  x[n-2]            tap  2
//
//  [NEGEDGE]  dffp5,6,7 (negedge, d_n_4)  — capture settled adder outputs
//             Multipliers combinational  (h=1, prod = input)
//
//  [POSEDGE]  dfp8_0,1,2 register products
//             add3 combinational (uses pre-posedge product values)
//             dfp8_3 registers add3 output    ← both on same posedge
//             prod22 also registered in dfp8_2 on this posedge
//             add4 combinational: add8_inter00 + prod22
//
//  [NEGEDGE]  dfp8_5 (d_n_8) registers add4 output → y_n
//
//  Total pipeline latency: 2 half-cycles (1 full clock) after delay-chain fills.
//  Delay chain fills after 5 negedge cycles (con4 valid from negedge 5).
//  First valid y_n: negedge cycle 6.
// ============================================================

module dual_pipe_5_tap (
    input clk,
    input rst_n,
    input [3:0] x_n,
    output [7:0] y_n,
    output add_overflow,
    output mul_overflow
  );

  reg [3:0] h0, h1, h2;   // FIR coefficients h0=h4=1, h1=h3=1, h2=1
  initial begin
    h0 <= 4'b0001;
    h1 <= 4'b0001;
    h2 <= 4'b0001;
  end

  // ── 5-stage posedge delay chain ───────────────────────────
  // At negedge N (after posedge N), settled values:
  //   con0=x[N], con1=x[N-1], con2=x[N-2], con3=x[N-3], con4=x[N-4]
  wire [3:0] con0, con1, con2, con3, con4;
  d_p_4 dffp0(clk, rst_n, x_n,  con0);
  d_p_4 dffp1(clk, rst_n, con0, con1);
  d_p_4 dffp2(clk, rst_n, con1, con2);
  d_p_4 dffp3(clk, rst_n, con2, con3);
  d_p_4 dffp4(clk, rst_n, con3, con4);   // extra stage vs posedge-only design

  // ── Combinational adders ───────────────────────────────────
  // These see POST-posedge settled values and are captured at NEGEDGE.
  // add0: x_n + con4  →  taps 0 and 4  (stim[N] + stim[N-4])
  // add1: con1 + con3 →  taps 1 and 3  (stim[N-1] + stim[N-3])
  // con2 forwarded    →  tap 2          (stim[N-2])
  wire [3:0] inter0, inter1;
  wire       car0, car1;
  adder_4 add0(x_n,  con4, inter0, car0);   // taps 0, 4
  adder_4 add1(con1, con3, inter1, car1);   // taps 1, 3

  // ── Negedge registers: adder outputs → multiplier inputs ──
  wire [3:0] inter00, inter11, con22;
  wire       car00, car11;
  d_n_4   dffn0(clk, rst_n, inter0, inter00);  // h0*(x[n]+x[n-4])
  d_n_4   dffn1(clk, rst_n, inter1, inter11);  // h1*(x[n-1]+x[n-3])
  d_n_4   dffn2(clk, rst_n, con2,   con22);    // h2*x[n-2]  — forward con2, NOT con1
  dff_neg dfn_c0(clk, rst_n, car0,  car00);
  dff_neg dfn_c1(clk, rst_n, car1,  car11);

  // ── Combinational multipliers (h=1 so prod=input) ─────────
  wire [7:0] prod_inter0, prod_inter1, prod_inter2;
  multiplier mul0(inter00, h0, prod_inter0);
  multiplier mul1(inter11, h1, prod_inter1);
  multiplier mul2(con22,   h2, prod_inter2);

  // ── Posedge registers: products ───────────────────────────
  wire [7:0] prod_inter00, prod_inter11, prod_inter22;
  d_p_8 dfp8_0(clk, rst_n, prod_inter0, prod_inter00);
  d_p_8 dfp8_1(clk, rst_n, prod_inter1, prod_inter11);
  d_p_8 dfp8_2(clk, rst_n, prod_inter2, prod_inter22);

  assign mul_overflow = prod_inter00[7] | prod_inter11[7] | prod_inter22[7];

  // ── add3: first 8-bit adder + posedge register ────────────
  // add3 uses pre-posedge product values (non-blocking semantics):
  // effectively sees the previous negedge's products.
  // dfp8_3 captures at the same posedge as dfp8_0-2 so it sees old prod values.
  wire [7:0] add8_inter0, add8_inter00;
  wire       add8_car0,   add8_car00;
  adder_8 add3(prod_inter0, prod_inter1, add8_inter0, add8_car0);
  d_p_8   dfp8_3(clk, rst_n, add8_inter0,  add8_inter00);
  dff_pos dfp_c2(clk, rst_n, add8_car0,    add8_car00);

  // ── add4: second 8-bit adder (prod22 already aligned) ─────
  // add8_inter00 and prod_inter22 both captured on same posedge → aligned.
  wire [7:0] add8_inter1;
  wire       add8_car1, add8_car11;
  adder_8 add4(add8_inter00, prod_inter22, add8_inter1, add8_car1);
  dff_pos dfp_c3(clk, rst_n, add8_car1, add8_car11);

  // ── Negedge output register → y_n ─────────────────────────
  wire [7:0] add8_inter11;
  d_n_8 dfp8_5(clk, rst_n, add8_inter1, add8_inter11);

  assign add_overflow = car00 | car11 | add8_car00 | add8_car11;
  assign y_n          = add8_inter11;

endmodule