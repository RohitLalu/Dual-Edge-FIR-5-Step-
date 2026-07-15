`ifndef D_N_4_V
`define D_N_4_V

`include "dff_neg.v"

module d_n_4 (
    input clk,
    input rst_n,
    input [3:0] in,
    output [3:0] out
  );

  dff_neg d0(clk,rst_n,in[0],out[0]);
  dff_neg d1(clk,rst_n,in[1],out[1]);
  dff_neg d2(clk,rst_n,in[2],out[2]);
  dff_neg d3(clk,rst_n,in[3],out[3]);

endmodule

`endif