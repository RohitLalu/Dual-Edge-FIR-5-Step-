`ifndef MUX_4_2_1_V
`define MUX_4_2_1_V

module mux_4_2_1 (
    input [3:0] in_a,
    input [3:0] in_b,
    input select,
    output reg [3:0] out
);
    assign out = (select?in_a:in_b);
endmodule

`endif