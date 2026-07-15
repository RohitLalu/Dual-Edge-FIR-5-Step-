`ifndef MUX_4_V
`define MUX_4_V

module mux_4 (
    input [5:0] in_a,
    input [5:0] in_b,
    input [5:0] in_c,
    input [5:0] in_d,
    input [1:0] select,
    output reg [3:0] out
);
    assign out = (select[1]?(select[0]?in_d:in_c):(select[0]?in_b:in_a));
endmodule

`endif