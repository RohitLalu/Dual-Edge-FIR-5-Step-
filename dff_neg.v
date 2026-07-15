`ifndef DFF_NEG_V
`define DFF_NEG_V

module dff_neg (
    input clk,
    input rst_n,
    input d,
    output reg q
  );
  always@(negedge clk or negedge rst_n)
  begin
    if (!rst_n)
      q<=1'b0;
    else
    begin
      q<=d;
    end
  end

endmodule

`endif
