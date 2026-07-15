`ifndef DFF_POS_V
`define DFF_POS_V

module dff_pos (
    input clk,
    input rst_n,
    input d,
    output reg q
);
    always@(posedge clk or negedge rst_n) begin
        if (!rst_n) q<=1'b0;
        else begin
            q<=d;
        end
    end
    
endmodule

`endif