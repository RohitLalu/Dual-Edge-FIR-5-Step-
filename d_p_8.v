`ifndef D_P_8_V
`define D_P_8_V

`include "dff_pos.v"

module d_p_8 (
    input clk,
    input rst_n,
    input [7:0] in,
    output [7:0] out
  );

  dff_pos d0(clk,rst_n,in[0],out[0]);
  dff_pos d1(clk,rst_n,in[1],out[1]);
  dff_pos d2(clk,rst_n,in[2],out[2]);
  dff_pos d3(clk,rst_n,in[3],out[3]);
  dff_pos d4(clk,rst_n,in[4],out[4]);
  dff_pos d5(clk,rst_n,in[5],out[5]);
  dff_pos d6(clk,rst_n,in[6],out[6]);
  dff_pos d7(clk,rst_n,in[7],out[7]);

endmodule

`endif