
`ifndef MY_HALF_ADDER_V
`define MY_HALF_ADDER_V

module my_half_adder (
    input a,
    input b,
    output sum,
    output carry
);
    assign sum = a^b;
    assign carry = a&b;

endmodule

`endif