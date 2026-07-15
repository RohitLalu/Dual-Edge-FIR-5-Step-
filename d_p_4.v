`ifndef D_P_4_V
`define D_P_4_V

`include "dff_pos.v"

module d_p_4 (
    input clk,
    input rst_n,
    input [3:0] in,
    output [3:0] out
  );

  dff_pos d0(clk,rst_n,in[0],out[0]);
  dff_pos d1(clk,rst_n,in[1],out[1]);
  dff_pos d2(clk,rst_n,in[2],out[2]);
  dff_pos d3(clk,rst_n,in[3],out[3]);

endmodule

`endif
