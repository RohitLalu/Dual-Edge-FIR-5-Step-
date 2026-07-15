`ifndef CSA_4_V
`define CSA_4_V

`include "carry_save_adder.v"

module csa_4 (
    input [3:0] in_a,
    input [3:0] in_b,
    input [3:0] in_c,
    input [3:0] in_d,
    output reg [5:0] out
);
    wire [3:0] sum0,car0;
    wire [3:0] sum1,carry1;
    csa csa1 (in_a,in_b,in_c,sum0,car0);
    csa csa2 (sum0,car0,in_d,sum1,carry1);

    //ripple
    wire c1,c2,c3;
    assign out[0]=sum1[0];
    my_half_adder ha1(sum1[1],carry1[0],out[1],c1);
    full_adder fa1(sum1[2],carry1[1],c1,out[2],c2);
    full_adder fa2(sum1[3],carry1[2],c2,out[3],c3);
    my_half_adder ha2(c3,carry1[3],out[4],out[5]);
    
endmodule

`endif