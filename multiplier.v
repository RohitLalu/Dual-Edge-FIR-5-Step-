`ifndef MULTIPLIER_V
`define MULTIPLIER_V

`include "my_half_adder.v"
`include "full_adder.v"

module multiplier (
    input [3:0] in_a,
    input [3:0] in_b,
    output [7:0] prod
  );
  wire p00,p01,p02,p03;
  wire p10,p11,p12,p13;
  wire p20,p21,p22,p23;
  wire p30,p31,p32,p33;
  assign p00=in_a[0]&in_b[0];
  assign p01=in_a[0]&in_b[1];
  assign p02=in_a[0]&in_b[2];
  assign p03=in_a[0]&in_b[3];
  assign p10=in_a[1]&in_b[0];
  assign p11=in_a[1]&in_b[1];
  assign p12=in_a[1]&in_b[2];
  assign p13=in_a[1]&in_b[3];
  assign p20=in_a[2]&in_b[0];
  assign p21=in_a[2]&in_b[1];
  assign p22=in_a[2]&in_b[2];
  assign p23=in_a[2]&in_b[3];
  assign p30=in_a[3]&in_b[0];
  assign p31=in_a[3]&in_b[1];
  assign p32=in_a[3]&in_b[2];
  assign p33=in_a[3]&in_b[3];

  //s0
  //assign prod[0]=p00;
  //s1
  wire c1,s1;
  my_half_adder ha1 (p01,p10,s1,c1);
  //s2
  wire s_21,c_21;
  wire c2,s2;
  full_adder fa1 (p02,p11,p20,s_21,c_21);
  full_adder fa2 (s_21,c_21,c1,s2,c2);
  //s3
  wire s_31,c_31;
  wire s_32,c_32;
  wire c3,s3;
  full_adder fa3 (p03,p12,p21,s_31,c_31);
  full_adder fa4 (p30,s_31,c_31,s_32,c_32);
  full_adder fa5 (s_32,c_32,c2,s3,c3);
  //s4
  wire s_41,c_41;
  wire c4,s4;
  full_adder fa6 (p13,p22,p31,s_41,c_41);
  full_adder fa7 (s_41,c_41,c3,s4,c4);
  //s5
  wire c5,s5;
  full_adder fa8 (p23,p32,c4,s5,c5);
  //s6,s7
  wire s6,s7;
  my_half_adder ha2 (p33,c5,s6,s7);

  assign prod={s7,s6,s5,s4,s3,s2,s1,p00};

endmodule

`endif
