# Dual-Edge-FIR-5-Step-

Moving Average Filter (5-tap FIR) implementations in Verilog with multiple pipeline schedules and testbenches.

## Overview

This repository contains several Verilog implementations of a 5-tap Finite Impulse Response (FIR) moving-average filter (h = [1,1,1,1,1]) and supporting arithmetic modules. It demonstrates three implementation styles:

- normal_5_tap.v — straightforward combinational adders + multipliers
- pipelined_5_tap.v — pipelined registers to improve timing
- dual_pipe_5_tap.v — dual-edge (pos/neg) pipelined schedule to reduce critical path and register count

Supporting modules include small adders, multipliers, and flip-flop wrappers used by the designs.

## Notable files

- Modules (filter implementations)
  - dual_pipe_5_tap.v — dual-edge clocked 5-tap FIR (primary example)
  - pipelined_5_tap.v — fully pipelined 5-tap FIR
  - normal_5_tap.v — non-pipelined/simple 5-tap FIR

- Arithmetic and primitives
  - multiplier.v — 4x4 combinational multiplier (produces 8-bit product)
  - adder_4bit.v — 4-bit adder built from half/full adders
  - adder_8bit.v — 8-bit adder (used to accumulate products)
  - full_adder.v, my_half_adder.v — basic adder building blocks

- Flip-flop / register wrappers (pos/neg, width variants)
  - d_p_4.v, d_n_4.v — 4-bit posedge/negedge registers
  - d_p_8.v, d_n_8.v — 8-bit posedge/negedge registers
  - dff_pos.v, dff_neg.v — single-bit pos/neg edge registers

- Testbenches and simulation
  - tb_normal_5_tap.v
  - tb_pipelined_5_tap.v
  - tb_dual_pipe_5_tap.v
  - tb_*.vcd — example VCD outputs included
  - pipe_tb.py — Python helper (small utility used during simulation)

- Other helpers
  - multiplier.v, mux_4.v, mux_8.v, carry_save_adder.v, multiplier-related CSA files, and simple adders/multipliers used by the designs.

## Design notes

- Target filter: moving average (all coefficients = 1). The multiplier modules are used so the same structure can be adapted for other coefficient values.
- dual_pipe_5_tap implements a dual-edge pipeline schedule (registering on both posedge and negedge) to shorten the combinational path between registers. This reduces the required clock period compared to a purely posedge design.
- Pipelined and normal implementations show trade-offs between latency, area, and timing complexity. The dual-edge design reduces posedge register count at the cost of using negedge registers.

## How to simulate (quickstart)

These examples were written for common Verilog simulators (Icarus Verilog / iverilog + vvp). Example commands using iverilog:

1. Clone the repository and change directory:

   git clone https://github.com/RohitLalu/Dual-Edge-FIR-5-Step-.git
   cd Dual-Edge-FIR-5-Step-

2. Compile and run a testbench (example: pipelined design):

   iverilog -o sim_pipelined \
     pipelined_5_tap.v adder_4bit.v adder_8bit.v multiplier.v \
     d_p_4.v d_p_8.v dff_pos.v dff_neg.v tb_pipelined_5_tap.v
   vvp sim_pipelined

   This should produce a VCD file if the testbench writes one (check tb_*.v and the generated .vcd files in the repo).

3. Run the dual-edge testbench:

   iverilog -o sim_dual \
     dual_pipe_5_tap.v adder_4bit.v adder_8bit.v multiplier.v \
     d_p_4.v d_n_4.v d_p_8.v d_n_8.v dff_pos.v dff_neg.v tb_dual_pipe_5_tap.v
   vvp sim_dual

4. View VCD waveforms using a viewer such as GTKWave:

   gtkwave tb_dual_pipe_5_tap.vcd

Notes:
- The exact file list for compilation depends on the testbench you choose and which included files it expects. Add or remove helper modules to match includes.
- Alternatively you can use Verilator, Synopsys VCS, or vendor tools; adjust the compile/run commands accordingly.

## Example signals

- clk, rst_n — clock and active-low reset used across modules
- x_n (4-bit) — input sample (current)
- y_n (8-bit) — filter output (accumulated product sum)
- add_overflow, mul_overflow — overflow flags from adders/multipliers

## Extending the project

- Change coefficients h0/h1/h2 in the implementations to experiment with different FIR responses.
- Replace the simple 4x4 multiplier with a signed/extended multiplier if you need signed arithmetic.
- Add fixed-point scaling and saturation if you need robust overflow behavior.

## License & attribution

This repository currently does not contain an explicit license file. If you want the code to be open-source, add a LICENSE (e.g., MIT, Apache-2.0) file to the repository.

## Contact

For questions about the code or to suggest improvements, open an issue or contact the repository owner.
