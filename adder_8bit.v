`ifndef ADDER_8_V
`define ADDER_8_V

`include "my_half_adder.v"
`include "full_adder.v"


module adder_8 (
    input [7:0] in_a,
    input [7:0] in_b,
    output [7:0] sum,
    output carry
);
    //ripple carry adder
    wire sum1,sum2,sum3,sum4,sum5,sum6,sum7;
    wire car1,car2,car3,car4,car5,car6,car7;
        my_half_adder fa0(in_a[0],in_b[0],sum[0],car1);
        full_adder fa1(in_a[1],in_b[1],car1,sum1,car2);
        full_adder fa2(in_a[2],in_b[2],car2,sum2,car3);
        full_adder fa3(in_a[3],in_b[3],car3,sum3,car4);
        full_adder fa4(in_a[4],in_b[4],car4,sum4,car5);
        full_adder fa5(in_a[5],in_b[5],car5,sum5,car6);
        full_adder fa6(in_a[6],in_b[6],car6,sum6,car7);
        full_adder fa7(in_a[7],in_b[7],car7,sum7,carry);
        assign sum[1]=sum1;
        assign sum[2]=sum2;
        assign sum[3]=sum3;
        assign sum[4]=sum4;
        assign sum[5]=sum5;
        assign sum[6]=sum6;
        assign sum[7]=sum7;

    
endmodule

`endif