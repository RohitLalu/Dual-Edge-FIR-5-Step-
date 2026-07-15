`ifndef CSA_V
`define CSA_V

`include "my_half_adder.v"
`include "full_adder.v"
module csa (
    input [3:0] in_a,
    input [3:0] in_b,
    input [3:0] in_c,
    output reg [3:0] sum,
    output reg [3:0] carry);
  full_adder fa0(in_a[0],in_b[0],in_c[0],sum[0],carry[0]);
  full_adder fa1(in_a[1],in_b[1],in_c[1],sum[1],carry[1]);
  full_adder fa2(in_a[2],in_b[2],in_c[2],sum[2],carry[2]);
  full_adder fa3(in_a[3],in_b[3],in_c[3],sum[3],carry[3]);

  //ripple carry stage
//   wire c1,c2,c3;
//   assign out_put[0]=sum[0];
//   half_adder ha1(sum[1],carry[0],out_put[1],c1);
//   full_adder fa4(sum[2],carry[1],c1,out_put[2],c2);
//   full_adder fa5(sum[3],carry[2],c2,out_put[3],c3);
//   half_adder ha2(c3,carry[3],carry_out[0],carry_out[1]);

endmodule

`endif