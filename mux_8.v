`ifndef MUX_8_V
`define MUX_8_V

module mux_8 (
    input [7:0] in_a,
    input [7:0] in_b,
    input select,
    output reg [7:0] out
);
    assign out = (select?in_a:in_b);
endmodule

`endif