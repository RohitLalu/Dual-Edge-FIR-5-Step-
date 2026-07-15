`ifndef FULL_ADDER_V
`define FULL_ADDER_V


        module full_adder (
            input a,
            input b,
            input c,
            output sum,
            output carry
          );
          wire common;
          assign common=a^b;
          assign sum = common^c;
          assign carry = a&b | c&(common);


        endmodule

`endif
