#!/usr/bin/env python3
"""
run_and_check.py
================
Runs the pipelined_5_tap testbench with iverilog/vvp, parses the VCD,
compares y_n against the FIR golden model, and prints a short summary.

Usage
-----
    python run_and_check.py                     # compile + simulate + check
    python run_and_check.py --skip-sim          # re-use existing VCD
    python run_and_check.py --clk-ns 4          # if you change the clock period
"""

import argparse
import subprocess
import sys
from pathlib import Path

# ── Stimulus (must match TB exactly) ─────────────────────────
STIM = [0, 1, 2, 3, 4, 5, 6, 7, 7, 6, 5, 4, 3, 2, 1, 0,
        0, 0, 0, 0, 0]   # 16 data + 5 flush
TOTAL_CYCLES      = len(STIM)   # 21
FIRST_VALID_CYCLE = 9           # delay chain(4) + pipeline registers(4) + 1


# ── Golden model ─────────────────────────────────────────────
def build_golden():
    """
    Replicates the TB's shift-register golden model exactly.

    TB per-iteration (cycle C = i+1):
      fir_pipe shifts left, fir_pipe[0] = stim[i]
      fir_sum  = sum(fir_pipe)            <- FIR output at adder stage
      golden_pipe shifts left, golden_pipe[0] = fir_sum
      compare y_n to golden_pipe[3]       <- 4-deep pipeline delay

    Result: golden_pipe[3] at cycle C  =  fir_sum at cycle C-3
          = stim[C-4]+stim[C-5]+stim[C-6]+stim[C-7]+stim[C-8]  (0-indexed)
    """
    fir_pipe    = [0] * 5
    golden_pipe = [0] * 4
    golden      = {}

    for i in range(TOTAL_CYCLES):
        C = i + 1
        fir_pipe[4] = fir_pipe[3]; fir_pipe[3] = fir_pipe[2]
        fir_pipe[2] = fir_pipe[1]; fir_pipe[1] = fir_pipe[0]
        fir_pipe[0] = STIM[i]
        fir_sum = sum(fir_pipe)

        golden_pipe[3] = golden_pipe[2]; golden_pipe[2] = golden_pipe[1]
        golden_pipe[1] = golden_pipe[0]; golden_pipe[0] = fir_sum

        golden[C] = golden_pipe[3]

    return golden


# ── VCD parser ────────────────────────────────────────────────
def parse_vcd(vcd_path):
    """
    Minimal VCD parser. Returns signal change lists for
    y_n, add_overflow, mul_overflow as {name: [(time_ps, value), ...]}.
    """
    targets      = {"y_n", "add_overflow", "mul_overflow"}
    id_to_name   = {}
    changes      = {s: [] for s in targets}
    current_time = 0

    with open(vcd_path) as f:
        for raw in f:
            line = raw.strip()
            if not line:
                continue

            if line.startswith("#"):
                current_time = int(line[1:])
                continue

            if line.startswith("$var"):
                parts = line.split()
                if len(parts) >= 5:
                    vid  = parts[3]
                    name = parts[4].split("[")[0]   # strip bus index
                    if name in targets:
                        id_to_name[vid] = name
                continue

            if line.startswith("b"):
                parts = line.split()
                if len(parts) == 2:
                    raw_val, vid = parts
                    if vid in id_to_name:
                        vs = raw_val[1:]
                        val = -1 if ("x" in vs or "z" in vs) else int(vs, 2)
                        changes[id_to_name[vid]].append((current_time, val))
                continue

            if len(line) >= 2 and line[0] in "01xz":
                vid = line[1:]
                if vid in id_to_name:
                    val = -1 if line[0] in "xz" else int(line[0])
                    changes[id_to_name[vid]].append((current_time, val))

    return changes


def signal_at(changes_list, time_ps):
    """Most recent value of a signal at or before time_ps."""
    val = 0
    for t, v in changes_list:
        if t <= time_ps:
            val = v
        else:
            break
    return val


# ── Simulation runner ─────────────────────────────────────────
def run_sim(tb_file, vcd_file):
    print(f"[SIM] Compiling: {tb_file}")
    r = subprocess.run(["iverilog", "-g2005", "-o", "sim_out", tb_file],
                       capture_output=True, text=True)
    if r.returncode != 0:
        print("[ERROR] iverilog failed:\n" + r.stderr)
        sys.exit(1)

    print("[SIM] Running simulation...")
    r = subprocess.run(["vvp", "sim_out"], capture_output=True, text=True)
    print(r.stdout)
    if r.returncode != 0:
        print("[ERROR] vvp failed:\n" + r.stderr)
        sys.exit(1)

    if not Path(vcd_file).exists():
        print(f"[ERROR] VCD not found: {vcd_file}")
        sys.exit(1)
    print(f"[SIM] VCD written to {vcd_file}")


# ── Analysis ──────────────────────────────────────────────────
def analyse(vcd_path, clock_period_ns=6.0):
    """
    Sample timing derivation (verified against sim output):
      clk starts 0, posedges at t = period/2, 3*period/2, 5*period/2, ...
      Reset held for 2 posedges, released #1 after second.
      First loop posedge at t = 5*period/2  (= 15 ns for 6 ns clock).
      TB checks at posedge + 5 ns  (#1 x_n update + #4 settle).
      => check_time_ps[C] = (5*period/2 + (C-1)*period + 5) * 1000
      For 6 ns: C=1 → 20000 ps, C=2 → 26000 ps  ✓ matches simulation output.
    """
    changes = parse_vcd(vcd_path)
    if not any(changes.values()):
        print("[ERROR] No signals found in VCD — check that dumpvars covers the TB.")
        sys.exit(1)

    golden = build_golden()

    half     = clock_period_ns / 2
    t0_check = 5 * half + 5   # check time (ns) for cycle 1

    passes, fails, failures = 0, 0, []

    for C in range(1, TOTAL_CYCLES + 1):
        expected    = golden[C]
        t_sample_ps = int((t0_check + (C - 1) * clock_period_ns) * 1000)

        y_val   = signal_at(changes["y_n"],           t_sample_ps)
        add_ovf = signal_at(changes["add_overflow"],  t_sample_ps)
        mul_ovf = signal_at(changes["mul_overflow"],  t_sample_ps)
        x_in    = STIM[C - 1]   # stim applied this cycle (for display)

        # Only assert from FIRST_VALID_CYCLE onwards
        if C < FIRST_VALID_CYCLE:
            continue

        if y_val == -1:
            reason = "X/Z on y_n"
        elif y_val != expected:
            reason = f"y_n mismatch (got {y_val}, expected {expected}, off by {y_val-expected:+d})"
        elif add_ovf != 0:
            reason = "add_overflow asserted"
        elif mul_ovf != 0:
            reason = "mul_overflow asserted"
        else:
            reason = None

        if reason is None:
            passes += 1
        else:
            fails += 1
            failures.append({"cycle": C, "x_n": x_in, "got": y_val,
                              "expected": expected, "reason": reason})

    # ── Report ────────────────────────────────────────────────
    total = passes + fails
    print("\n" + "=" * 54)
    print("  pipelined_5_tap — VCD Analysis Report")
    print("=" * 54)
    print(f"  Clock period      : {clock_period_ns} ns")
    print(f"  First valid cycle : {FIRST_VALID_CYCLE}")
    print(f"  Cycles checked    : {total}  ({passes} pass, {fails} fail)")
    print("-" * 54)

    if fails == 0:
        print("  ✓  ALL CHECKS PASSED")
        print()
        print("  Confirmed:")
        print("    ✓  y_n matches FIR golden for all checked cycles")
        print("    ✓  add_overflow = 0  for x_n ∈ [0..7]")
        print("    ✓  mul_overflow = 0  for x_n ∈ [0..7]")
    else:
        print(f"  ✗  {fails} FAILURE(S)\n")

        # Group by failure type
        by_type = {}
        for f in failures:
            key = f["reason"].split("(")[0].strip()
            by_type.setdefault(key, []).append(f)

        for rtype, items in sorted(by_type.items(), key=lambda x: -len(x[1])):
            print(f"  {rtype} : {len(items)} cycle(s)")

        print(f"\n  {'Cycle':>5}  {'x_n':>4}  {'got':>6}  {'expected':>8}  Reason")
        print("  " + "-" * 60)
        for f in failures:
            print(f"  {f['cycle']:5d}  {f['x_n']:4d}  "
                  f"{str(f['got']):>6}  {f['expected']:8d}  {f['reason']}")

        # Diagnosis
        mismatches = [f for f in failures if "mismatch" in f["reason"]]
        if mismatches:
            offsets = [f["got"] - f["expected"]
                       for f in mismatches if isinstance(f["got"], int)]
            print("\n  Diagnosis:")
            if offsets and all(o == offsets[0] for o in offsets):
                print(f"    Constant offset {offsets[0]:+d} on every cycle.")
                print(f"    → golden_pipe depth or sample timestamp is wrong by 1 cycle.")
            elif offsets and all(o > 0 for o in offsets):
                print("    y_n always too HIGH → likely a tap is double-counted.")
            elif offsets and all(o < 0 for o in offsets):
                print("    y_n always too LOW  → likely a tap or partial sum is lost.")
            else:
                print("    Irregular offsets → pipeline stage timing misalignment.")
                print("    Check alignment of prod_inter2xx path vs add8_inter00.")

    print("=" * 54)
    return fails == 0


# ── Entry point ───────────────────────────────────────────────
def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--tb",       default="tb_pipelined_5_tap.v")
    ap.add_argument("--vcd",      default="tb_pipelined_5_tap.vcd")
    ap.add_argument("--skip-sim", action="store_true")
    ap.add_argument("--clk-ns",   type=float, default=6.0)
    args = ap.parse_args()

    if not args.skip_sim:
        run_sim(args.tb, args.vcd)

    ok = analyse(args.vcd, clock_period_ns=args.clk_ns)
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()