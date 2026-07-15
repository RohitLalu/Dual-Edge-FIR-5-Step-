`include "adder_8bit.v"
`include "adder_4bit.v"
//`include "d_n_4.v"
`include "d_p_4.v"
`include "d_p_8.v"
`include "multiplier.v"

module pipelined_5_tap (
    input clk,
    input rst_n,
    input [3:0] x_n,
    output [7:0] y_n,
    output add_overflow,
    output mul_overflow
  );
  //parameter h_n is already defined as per system
  reg [3:0] h0,h1,h2; //h0=h4,h1=h3
  initial
  begin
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
  wire [3:0] inter00,inter11,con11;
  wire car00,car11;

  adder_4 add0(x_n,con3,inter0,car0);
  adder_4 add1(con0,con2,inter1,car1);

  d_p_4 dffp4(clk,rst_n,inter0,inter00); //sum1
  d_p_4 dffp5(clk,rst_n,inter1,inter11); //sum2
  d_p_4 dffp6(clk,rst_n,con1,con11); //con1 x[n-2]

  dff_pos dfp0(clk,rst_n,car0,car00);
  dff_pos dfp1(clk,rst_n,car1,car11);


  //assign add_overflow=car0|car1;
  //see down

  wire [7:0] prod_inter0,prod_inter1,prod_inter2;
  wire [7:0] prod_inter00,prod_inter11,prod_inter22;

  multiplier mul0(inter00,h0,prod_inter0);
  multiplier mul1(inter11,h1,prod_inter1);
  multiplier mul2(con11,h2,prod_inter2);

  d_p_8 dfp8_0(clk,rst_n,prod_inter0,prod_inter00); //h0*(x[n]+x[n-4]) reg
  d_p_8 dfp8_1(clk,rst_n,prod_inter1,prod_inter11); //h1*(x[n-1]+x[n-3]) reg
  d_p_8 dfp8_2(clk,rst_n,prod_inter2,prod_inter22); //h2*(x[n-2]) reg

  assign mul_overflow = prod_inter00[7]|prod_inter11[7]| prod_inter22[7];

  wire [7:0] add8_inter0,add8_inter1;
  wire add8_car0,add8_car1;
  wire [7:0] add8_inter00,add8_inter11;
  wire add8_car00,add8_car11;
  // wire [7:0] prod_inter222;

  adder_8 add3(prod_inter0,prod_inter1,add8_inter0,add8_car0);
  d_p_8 dfp8_3(clk,rst_n,add8_inter0,add8_inter00);
  // d_p_8 dfp8_4(clk,rst_n,prod_inter22,prod_inter222); //second reg for matched timing and sync
  dff_pos dfp2(clk,rst_n,add8_car0,add8_car00);
  dff_pos dfp3(clk,rst_n,add8_car1,add8_car11);

  // adder_8 add4(add8_inter00,prod_inter222,add8_inter1,add8_car1);
  adder_8 add4(add8_inter00,prod_inter22,add8_inter1,add8_car1);

  d_p_8 dfp8_5(clk,rst_n,add8_inter1,add8_inter11);

  assign add_overflow=car00|car11|add8_car00|add8_car11;
  assign y_n = add8_inter11;

endmodule
