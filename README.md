# Parameterized Register Bank — Verilog RTL

A parameterized synchronous register bank implemented in Verilog HDL. The design supports configurable data width and depth, synchronous writes, registered reads, and an `rd_valid` output for address validity.

## Features

- Configurable `DATA_WIDTH` and `DEPTH`.
- Synchronous, active-high reset for the read interface.
- Synchronous write operation with invalid-address protection.
- Registered read data and `rd_valid`.
- Invalid read addresses return zero and deassert `rd_valid`.
- Memory contents are retained during reset.
- Same-address read/write returns the old value in RTL simulation because the design uses nonblocking assignments.

## Architecture

The register bank contains a storage array, a write path, an address-checked read path, and registered read outputs.

![Register-bank RTL schematic](docs/schematic.png)

## Parameters

| Parameter | Default | Description |
|---|---:|---|
| `DATA_WIDTH` | 8 | Number of bits stored per entry. |
| `DEPTH` | 8 | Number of storage locations; must be at least 1. |
| `ADDRESS_WIDTH` | `(DEPTH == 1) ? 1 : $clog2(DEPTH)` | Width of read and write addresses. |

For `DEPTH = 6`, the address width is 3 bits: addresses 0–5 are valid, while 6 and 7 are invalid.

## Interface

| Signal | Direction | Description |
|---|---|---|
| `clk` | Input | Rising-edge clock. |
| `rst` | Input | Synchronous, active-high reset. |
| `wr_en` | Input | Enables a write when the write address is valid. |
| `wr_data` | Input | Data written to the selected location. |
| `wr_address` | Input | Write address. |
| `rd_address` | Input | Read address sampled on every active clock edge. |
| `rd_data` | Output | Registered read data; zero for an invalid address. |
| `rd_valid` | Output | High when the sampled read address is valid. |

There is no separate read-enable input. A read is attempted on every rising edge when reset is inactive.

## Read/write behaviour

- Reset clears `rd_data` and `rd_valid`; it does not clear the memory array.
- A write occurs only when `wr_en` is high and `wr_address < DEPTH`.
- An invalid write address is ignored.
- A valid read address returns the addressed memory value and sets `rd_valid`.
- An invalid read address returns zero and clears `rd_valid`.
- A same-address read and write returns the old memory value in RTL simulation; the new value is stored for subsequent reads.

The physical read-during-write behaviour of an inferred memory primitive must be checked against the target device and synthesis results. RTL simulation alone does not establish the mapped hardware primitive's collision mode.

## Verification

The repository includes a testbench at `tb/tb_parameterized_register_bank.v`. It contains checks for:

1. Synchronous reset.
2. Valid write and read.
3. Same-address read/write old-data behaviour.
4. Visibility of the newly written value on a subsequent read.
5. Invalid write protection.
6. Invalid read handling.
7. Access to the last valid address for a non-power-of-two depth.
8. Memory retention during reset and write suppression while reset is active.

![Simulation waveform](docs/waveform.png)

The testbench prints pass messages and terminates with `ALL TESTS PASSED` if its checks complete without a fatal mismatch. Run it in Vivado/XSim to reproduce the result; no simulator log is claimed here as committed evidence.

### Run with Vivado/XSim

From the repository root, compile the RTL and testbench in Vivado, set `tb_parameterizer_register_bank` as the simulation top, and run behavioural simulation. The module name in the testbench is `tb_parameterizer_register_bank`.

## Repository layout

```text
parameterized-register-bank/
├── rtl/
│   └── parametised_register_bank.v
├── tb/
│   └── tb_parameterized_register_bank.v
├── docs/
│   ├── schematic.png
│   ├── tcl.png
│   └── waveform.png
├── DESIGN.md
└── README.md
```

## Limitations

- The memory array is not reset or initialized. Reading an unwritten but valid address can return an unknown value in simulation while `rd_valid` is high.
- There is no read-enable signal.
- Memory inference, area, timing, and physical read-during-write behaviour have not been established by the RTL description alone.
- `DEPTH` must be at least 1, and `ADDRESS_WIDTH` must be sufficient for the chosen depth.

## Tools

- Verilog HDL
- AMD Vivado / XSim

## Project status

Educational RTL project demonstrating parameterized storage, address validation, synchronous interfaces, and nonblocking-assignment semantics.
