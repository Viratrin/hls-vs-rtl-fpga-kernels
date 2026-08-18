# HLS vs. RTL FPGA Kernels — Revisited

Reproducibility artifacts for:

> V. R. Fertrin, C. D. Gill, and R. D. Chamberlain, **"Comparing High-Level Synthesis and RTL for Simple FPGA Kernels – Revisited,"** Reconfigurable Architectures Workshop (RAW), IPDPS 2026.

## What this is

This repo compares hand-optimized SystemVerilog RTL against Vitis HLS C++ implementations of three simple, well-defined FPGA compute kernels, targeting an AMD/Xilinx Artix-7 FPGA (`xc7a35tcsg324`) with Vivado / Vitis HLS 2025.2:

- **Population count (popcount)** — a pipelined, balanced adder-tree reduction over a 128-bit input.
- **Leading-zero count (LZC)** — a pipelined hierarchical reduction tree over a 128-bit input.
- **7-tap FIR filter** — a tapped delay-line filter with a Kogge–Stone prefix-adder summation (RTL) vs. a shift-register/multiply-accumulate loop (HLS).

For each kernel, the RTL implementation is a carefully hand-pipelined, architecture-aware design, while the HLS side sweeps across pragma configurations — an initial unpragma'd loop, a fully unrolled version, and partial `#pragma HLS UNROLL factor=N` variants — mirroring the comparison presented in the paper's Tables I–III.

## Repository layout

Each kernel has its own top-level folder with parallel `rtl/` and `hls/` subfolders:

```
<kernel>/
├── rtl/
│   ├── *.sv               # hand-written SystemVerilog source(s) (+ testbench where available)
│   ├── *.xdc               # Vivado timing constraint
│   └── reports/            # post-synthesis utilization report from Vivado
└── hls/
    ├── hls_config.cfg      # Vitis HLS component config (target part, flow)
    ├── variants/            # one .cpp per pragma configuration (initial, unrolled, factor2/4/8/...)
    └── reports/             # matching Vitis HLS csynth.rpt per variant
```

- `popcount/` — adder-tree RTL vs. HLS accumulation loop, 8 pragma variants.
- `lzc/` — reduction-tree RTL (with a self-checking testbench) vs. HLS early-exit loop, 8 pragma variants.
- `fir/` — Kogge–Stone RTL vs. HLS tapped-delay-line/MAC, 4 pragma variants.

## Results

The synthesis reports in each `reports/` folder correspond directly to the rows of Tables I–III in the paper (latency, initiation interval, LUT/FF/DSP utilization, and estimated Fmax). See the paper for the full methodology, results, and discussion.

## Citation

If you use this code, please cite:

```
V. R. Fertrin, C. D. Gill, and R. D. Chamberlain,
"Comparing High-Level Synthesis and RTL for Simple FPGA Kernels – Revisited,"
Reconfigurable Architectures Workshop (RAW), IPDPS 2026.
```
