`ifndef ADDER_4_V
`define ADDER_4_V

`include "my_half_adder.v"
`include "full_adder.v"


module adder_4 (
    input [3:0] in_a,
    input [3:0] in_b,
    output [3:0] sum,
    output  carry
);
    wire sum1,sum2,sum3;
    wire car1,car2,car3;
        my_half_adder fa0(in_a[0],in_b[0],sum[0],car1);
        full_adder fa1(in_a[1],in_b[1],car1,sum1,car2);
        full_adder fa2(in_a[2],in_b[2],car2,sum2,car3);
        full_adder fa3(in_a[3],in_b[3],car3,sum3,carry);
        assign sum[1]=sum1;
        assign sum[2]=sum2;
        assign sum[3]=sum3;

    
endmodule

`endif