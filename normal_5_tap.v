`include "adder_8bit.v"
`include "adder_4bit.v"
//`include "d_n_4.v"
`include "d_p_4.v"
`include "multiplier.v"

module normal_5_tap (
    input clk,
    input rst_n,
    input [3:0] x_n,
    output [7:0] y_n,
    output add_overflow,
    output mul_overflow
  );
  //parameter h_n is already defined as per system
  reg [3:0] h0,h1,h2; //h0=h4,h1=h3
  initial begin
    h0<=4'b0001;
    h1<=4'b0001;
    h2<=4'b0001;
  end

  wire [3:0] con0,con1,con2,con3;
  d_p_4 dffp0(clk,rst_n,x_n,con0);
  d_p_4 dffp1(clk,rst_n,con0,con1);
  d_p_4 dffp2(clk,rst_n,con1,con2);
  d_p_4 dffp3(clk,rst_n,con2,con3);

  wire [3:0] inter0,inter1;
  wire car0,car1;
  adder_4 add0(x_n,con3,inter0,car0);
  adder_4 add1(con0,con2,inter1,car1);

  //assign add_overflow=car0|car1;
  //see down

  wire [7:0] prod_inter0,prod_inter1,prod_inter2;
  wire mul_car0,mul_car1,mul_car2;
  multiplier mul0(inter0,h0,prod_inter0);
  multiplier mul1(inter1,h1,prod_inter1);
  multiplier mul2(con1,h2,prod_inter2);

  assign mul_overflow = prod_inter0[7]|prod_inter1[7]| prod_inter2[7];

  wire [7:0] add8_inter0,add8_inter1;
  wire add8_car0,add8_car1;
  adder_8 add3(prod_inter0,prod_inter1,add8_inter0,add8_car0);
  adder_8 add4(add8_inter0,prod_inter2,add8_inter1,add8_car1);

  assign add_overflow=car0|car1|add8_car0|add8_car1;
  assign y_n = add8_inter1;

endmodule
