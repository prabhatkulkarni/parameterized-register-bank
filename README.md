# Parameterized Register Bank

A parameterized synchronous register bank written in Verilog. It supports configurable data width and memory depth, synchronous writes, registered reads, and a `rd_valid` status output for read-address validity.

## Features

- Configurable `DATA_WIDTH` and `DEPTH` parameters.
- Synchronous write operation controlled by `wr_en`.
- Registered read data updated on the rising clock edge.
- `rd_valid` indicates whether the read address was valid for the current clocked read.
- Invalid write addresses are ignored.
- Invalid read addresses return zero and deassert `rd_valid`.
- Synchronous, active-high reset for the read interface.
- Memory contents are retained during reset.
- Simultaneous read and write to the same address exhibits old-data behaviour in RTL simulation because nonblocking assignments are used.

## Interface

| Signal | Direction | Width | Description |
|---|---|---:|---|
| `clk` | Input | 1 | Clock. Operations occur on the rising edge. |
| `rst` | Input | 1 | Synchronous, active-high reset. Resets `rd_data` and `rd_valid`. |
| `wr_en` | Input | 1 | Enables a write when asserted and `wr_address` is valid. |
| `wr_data` | Input | `DATA_WIDTH` | Data to be written into the selected memory location. |
| `wr_address` | Input | `ADDRESS_WIDTH` | Address used for writing. |
| `rd_address` | Input | `ADDRESS_WIDTH` | Address used for reading. |
| `rd_data` | Output | `DATA_WIDTH` | Registered read data. Zero is returned for an invalid read address. |
| `rd_valid` | Output | 1 | High when the read address sampled at the clock edge is valid; low during reset or for an invalid read address. |

## Parameters

| Parameter | Default | Description |
|---|---:|---|
| `DATA_WIDTH` | 8 | Number of bits stored in each register. |
| `DEPTH` | 8 | Number of storage locations. Must be at least 1. |
| `ADDRESS_WIDTH` | `(DEPTH == 1) ? 1 : $clog2(DEPTH)` | Width of the read and write addresses. It must be wide enough to represent every location and the invalid encodings that need to be detected. |

For example, when `DEPTH = 6`, `ADDRESS_WIDTH = 3`. Addresses 0 through 5 are valid, while 6 and 7 are invalid.

## Behaviour summary

| Condition at a rising clock edge | `rd_data` after the edge | `rd_valid` after the edge | Memory effect |
|---|---|---:|---|
| `rst = 1` | 0 | 0 | No write occurs; memory is retained. |
| Valid read address | Contents of the addressed location | 1 | No effect unless a valid write is also requested. |
| Invalid read address | 0 | 0 | No read from the memory array. |
| `wr_en = 1` and valid write address | Determined independently by the read address | Determined independently by the read address | Selected location is written. |
| `wr_en = 1` and invalid write address | Determined independently by the read address | Determined independently by the read address | Write is ignored. |
| Same valid address read and written in one cycle | Old memory value in RTL simulation | 1 | New write data is stored after the clocked nonblocking updates. |

There is no separate read-enable input: a read is attempted on every rising clock edge when reset is inactive.

## Repository layout

```text
parameterized-register-bank/
├── rtl/
│   └── parameterizer_register_bank.v
├── tb/
│   └── tb_parameterizer_register_bank.sv
├── docs/
│   └── waveform.png
├── DESIGN.md
└── README.md
```

Adjust filenames to match the files you actually commit. Do not commit generated Vivado cache or run directories.

## Verification

A self-checking testbench should cover at least:

1. Synchronous reset of `rd_data` and `rd_valid`.
2. Valid write followed by valid read.
3. Invalid write address being ignored.
4. Invalid read address returning zero with `rd_valid = 0`.
5. Simultaneous same-address read and write returning the old value in RTL simulation.
6. Memory retention during reset.
7. Non-power-of-two depth (for example, `DEPTH = 6`).
8. Minimum supported depth (`DEPTH = 1`).

Simulator: Vivado XSim
Configuration: DATA_WIDTH=8, DEPTH=6

Tests:
[PASS] Synchronous reset
[PASS] Valid read/write
[PASS] Invalid write
[PASS] Invalid read
[PASS] Same-address read/write
[PASS] Memory retention during reset

Result: ALL TESTS PASSED

How to check simulation record:
xvlog -sv rtl/parameterized_register_bank.v \
         tb/tb_parameterized_register_bank.sv

xelab tb_parameterized_register_bank -s regbank_sim

xsim regbank_sim -runall

## Limitations and implementation notes

- The memory array is not reset. Only `rd_data` and `rd_valid` are reset.
- The design has no read-enable signal; it samples a read address on every active rising edge.
- The old-data result for a same-address read/write is defined by this RTL's simulation semantics. If synthesis maps the array to a physical block RAM or memory macro, inspect the target's read-during-write mode and synthesis reports. Add explicit bypass logic or target-specific configuration if a different or guaranteed physical behaviour is required.
- Memory inference depends on the synthesis tool, target device, and coding pattern. This RTL should not be described as having been mapped to a particular memory primitive until that has been confirmed.
- `DEPTH` must be at least 1. `ADDRESS_WIDTH` must be consistent with `DEPTH`; do not override it with an insufficient width.

## Tools

- Verilog RTL
- Vivado Simulator (XSim) for simulation

## Project status

Educational RTL project. Simulation and synthesis results should be added after they have been run and checked.
