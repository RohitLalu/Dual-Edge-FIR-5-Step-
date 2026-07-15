`ifndef D_N_8_V
`define D_N_8_V

`include "dff_neg.v"

module d_n_8 (
    input clk,
    input rst_n,
    input [7:0] in,
    output [7:0] out
  );

  dff_neg d0(clk,rst_n,in[0],out[0]);
  dff_neg d1(clk,rst_n,in[1],out[1]);
  dff_neg d2(clk,rst_n,in[2],out[2]);
  dff_neg d3(clk,rst_n,in[3],out[3]);
  dff_neg d4(clk,rst_n,in[4],out[4]);
  dff_neg d5(clk,rst_n,in[5],out[5]);
  dff_neg d6(clk,rst_n,in[6],out[6]);
  dff_neg d7(clk,rst_n,in[7],out[7]);

endmodule

`endif