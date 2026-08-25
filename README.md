# 2D Convolution based Image Filtering

An FSM-controlled 3×3 2D convolution engine in Verilog for streaming image filtering (edge
detection). Implemented and tested on Xilinx Vivado, targeting the ZedBoard (Zynq-7000).

## Overview

Rather than buffering an entire image on-chip, the design streams pixels in row-major order and
keeps only the three most recent image rows in memory at any time, using three BRAMs as a
line-buffer / sliding-window. A finite state machine sequences loading, window addressing, and
row-shifting, while a MAC unit accumulates the 3×3 kernel-weighted pixel products for each window
position as the window slides across the frame.

The kernel is currently fixed to a discrete Laplacian (edge-detection) kernel:

```
 0  1  0
 1 -4  1
 0  1  0
```

## Files

| File | Description |
|---|---|
| `conv.v` | Top-level convolution engine (`conv`): triple-BRAM line buffer, FSM control, and MAC |
| `conv_tb.v` | Testbench: streams a test image from `cameraman.txt`, feeds it through the design, and writes the filtered output to `conv_output.txt` |

## Design details

- **Parameters:** `M` = image row width (pixels per row, default 960), `N` = kernel size (3).
- **Memory:** Three single-port BRAMs (`A1`, `A2`, `A3`), each holding one image row, driven on a
  separate memory clock (`clk_2`) from the FSM clock (`clk`).
- **FSM stages:** `INIT` → `LOAD_A1/A2/A3` (fill the first three rows) → `PREP_MAC` → `SET_ADDR` /
  `WAIT_MEM` / `MAC_OP` (slide the 3×3 window across the row, accumulating kernel products) →
  `MAC_DONE` → `SHIFT_ADDR` / `MEM_WAIT` / `SHIFT_DATA` (shift row buffers down: A2→A1, A3→A2, new
  row→A3) → repeats until the frame is exhausted → `DONE`.
- **MAC:** 8-bit unsigned pixel data multiplied by signed kernel coefficients, accumulated into a
  20-bit signed output (`mac`), flagged valid via `out_ready`.

## Simulation

Run `conv_tb.v` in Vivado's XSim (or any Verilog simulator) with a `cameraman.txt` pixel file
(one 8-bit pixel value per line, row-major) in the working directory. The filtered pixel stream is
written to `conv_output.txt` as each output becomes valid.
