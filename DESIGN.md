# Design Description — Parameterized Register Bank

## 1. Objective

The module implements a small parameterized storage array with a synchronous write interface and a registered read interface. The `rd_valid` output distinguishes a valid read response from an invalid read address.

The design is intended to practise RTL specification, parameterization, sequential logic, address-range checking, nonblocking assignment semantics, and interface design.

## 2. Architecture

The design contains:

- A memory array with `DEPTH` entries.
- Each entry stores `DATA_WIDTH` bits.
- A write path controlled by `wr_en` and `wr_address`.
- A registered read path controlled by `rd_address`.
- A one-bit `rd_valid` output.

Conceptually:

```text
                     +-------------------------+
wr_data ------------>|                         |
wr_address --------->|      Memory array       |<--------- rd_address
wr_en -------------->|      DEPTH x WIDTH      |              |
                     |                         |              v
                     +-------------------------+        Read selection
                              ^                             |
                              |                             v
                         Clocked write                 +-----------+
                                                       | Read-data |
clk -------------------------------------------------->| register  |----> rd_data
rst -------------------------------------------------->|           |
                                                       +-----------+
                                                             |
                                                             v
                                                        rd_valid
```

The diagram is conceptual. The actual memory implementation selected by synthesis has not been established.

## 3. Parameters and address range

| Parameter | Purpose |
|---|---|
| `DATA_WIDTH` | Number of bits per memory entry. |
| `DEPTH` | Number of entries in the memory array. |
| `ADDRESS_WIDTH` | Number of bits in each address. |

The default address width is:

```verilog
(DEPTH == 1) ? 1 : $clog2(DEPTH)
```

For a depth of six:

- `ADDRESS_WIDTH = 3`.
- Valid addresses are 0, 1, 2, 3, 4, and 5.
- Encoded addresses 6 and 7 are outside the implemented memory range.

The design assumes `DEPTH >= 1` and a sufficient `ADDRESS_WIDTH`.

## 4. Clocked behaviour

All state updates occur on the rising edge of `clk`.

### 4.1 Reset

Reset is synchronous and active-high. When `rst` is sampled high at a rising edge:

```verilog
rd_data  <= '0;
rd_valid <= 1'b0;
```

The reset branch has priority over the write and read operations. Therefore, a write request is ignored while reset is asserted. The memory array itself is not reset and retains its previous contents.

### 4.2 Write operation

A write occurs when both conditions are true:

```verilog
wr_en && (wr_address < DEPTH)
```

The selected memory entry receives `wr_data` through a nonblocking assignment. If the write address is invalid, the write is ignored and memory remains unchanged.

### 4.3 Read operation

There is no read-enable input. On every rising edge when reset is inactive:

- If `rd_address < DEPTH`, `rd_data` receives the addressed memory entry and `rd_valid` becomes 1.
- Otherwise, `rd_data` becomes zero and `rd_valid` becomes 0.

`rd_valid` indicates that the sampled read address is within the implemented memory range. It does not indicate that the numerical data value changed.

### 4.4 Simultaneous read and write

Read and write checks are independent. If a valid read and a valid write target the same address on the same rising edge, the RTL uses nonblocking assignments:

```verilog
memory[wr_address] <= wr_data;
rd_data <= memory[rd_address];
```

In RTL simulation, the right-hand side of the read assignment is evaluated using the old memory contents. Therefore, `rd_data` receives the old value, while the memory entry is updated with `wr_data` after the nonblocking updates are applied.

This is old-data (read-first) behaviour in RTL simulation. A physical memory primitive may have configurable or device-specific read-during-write behaviour. Confirm the mapped target's behaviour rather than assuming that RTL simulation alone proves the hardware collision mode.

## 5. Priority and decision table

| Priority / condition | `rd_data` | `rd_valid` | Write effect |
|---|---:|---:|---|
| Reset asserted | 0 | 0 | Suppressed |
| Reset inactive, valid read | Read memory value | 1 | Independent valid write may occur |
| Reset inactive, invalid read | 0 | 0 | Independent valid write may occur |
| Invalid write address | Based on read address | Based on read address | Ignored |
| Valid same-address read/write | Old value in RTL simulation | 1 | New value stored |

The reset branch takes priority over all normal operations. Outside reset, read validity and write validity are checked independently.

## 6. Verification plan

The testbench should use a clock and drive inputs away from the active sampling edge. Check outputs after the rising edge and allow nonblocking assignments to settle before comparing values.

| Test | Stimulus | Expected result |
|---|---|---|
| Reset | Assert `rst` at a rising edge | `rd_data = 0`, `rd_valid = 0`; memory retained |
| Valid write | Assert `wr_en` with a valid address | Selected memory entry updated |
| Valid read | Read a valid address | `rd_data` equals stored data; `rd_valid = 1` |
| Invalid write | Write to an address `>= DEPTH` | No memory entry changes |
| Invalid read | Read an address `>= DEPTH` | `rd_data = 0`, `rd_valid = 0` |
| Same-address collision | Read and write one valid address on the same edge | Old value returned in RTL simulation; new value is stored |
| Reset with write request | Assert reset and `wr_en` together | Outputs reset; write suppressed; memory retained |
| Non-power-of-two depth | Use `DEPTH = 6` | Addresses 0–5 accepted; 6–7 rejected |
| Minimum depth | Use `DEPTH = 1` | Address 0 accepted; address 1 rejected |

**Verification outcome:** Pending execution in Vivado/XSim. Record the simulator version, test result, and any failing cases after running the testbench.

## 7. Known limitations

1. The memory array is not reset or initialized by this RTL. Reading an unwritten location may produce an unknown value in simulation, while `rd_valid` can still be high because the address itself is valid.
2. There is no read-enable input. The read address is sampled every rising edge outside reset.
3. The design specifies old-data behaviour in RTL simulation for a same-address collision; physical implementation behaviour must be checked against the target memory primitive.
4. The RTL has not yet been associated with a confirmed FPGA memory primitive or a measured area/timing result.
5. The current parameter list exposes `ADDRESS_WIDTH` as a parameter. It must not be overridden with a width too small for the chosen `DEPTH`.

## 8. Design decisions

- Reset is synchronous and active-high.
- Reset clears the read output and validity flag, but does not clear storage.
- Invalid writes are ignored.
- Invalid reads return zero and deassert `rd_valid`.
- `rd_valid` reports address validity for the sampled read, not whether the payload changed.
- Same-address read/write uses old-data semantics in RTL simulation.
