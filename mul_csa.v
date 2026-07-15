`ifndef MUL_CSA_V
`define MUL_CSA_V

`include "csa_4.v"
`include "mux_4_2_1.v"
`include "mux_4.v"

module mul_csa (
    input [3:0] in_a,
    input [3:0] in_b,
    output [9:0] prod,
  );

  reg [7:0] a_b0,a_b1,a_b2,a_b3;
  always@(*)
  begin
    a_b0<=in_a;
    a_b1<=in_a<<1;
    a_b2<=in_a<<2;
    a_b3<=in_a<<3;
  end
  wire [5:0] out1,out2,out3,out4,out5,out6;
  wire [3:0] int0,int1,int2,int3,int5,int6,int7;
  mux_4_2_1 m11 (a_b0[3:0],4'b000,in_b[0],int0);
  mux_4_2_1 m12 (a_b1[3:0],4'b000,in_b[1],int1);
  mux_4_2_1 m13 (a_b2[3:0],4'b000,in_b[2],int2);
  mux_4_2_1 m14 (a_b3[3:0],4'b000,in_b[3],int3);

  mux_4_2_1 m16 (a_b1[7:4],4'b000,in_b[1],int5);
  mux_4_2_1 m17 (a_b2[7:4],4'b000,in_b[2],int6);
  mux_4_2_1 m18 (a_b3[7:4],4'b000,in_b[3],int7);

  csa_4 csa0 (int0,int1,int2,int3,out1);

  csa_4 csa1 (4'b000,int5,int6,int7,out2);
  csa_4 csa2 (4'b001,int5,int6,int7,out3);
  csa_4 csa3 (4'b010,int5,int6,int7,out4);
  csa_4 csa4 (4'b011,int5,int6,int7,out5);

  mux_4 m1(out2,out3,out4,out5,out1[5:4],out6);
  assign prod = {out6,out1[3:0]};
  // need only first 8 bits though

endmodule

`endif