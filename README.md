# Asynchronous FIFO

A parameterized asynchronous FIFO (First-In First-Out) buffer implemented in Verilog HDL, designed for safe data transfer between two independent clock domains.

## Architecture

This design follows the methodology described by **Clifford E. Cummings** (Sunburst Design) for reliable clock domain crossing using Gray-coded pointers and two-flop synchronizers.

![Async FIFO Architecture](docs/async_fifo_architecture.png)

### Key Design Features

- **Gray-code pointers**: Only one bit changes per clock cycle, eliminating multi-bit metastability hazards during clock domain crossing
- **Two-flop synchronizers**: Each Gray-coded pointer passes through a pair of flip-flops clocked by the destination domain, providing metastability resolution
- **Conservative flag generation**: The `wfull` and `rempty` flags may be asserted a cycle or two early due to synchronization latency, but are never asserted late, guaranteeing no data corruption
- **Parameterized width and depth**: Configurable `DATA_WIDTH` and `ADDR_WIDTH` (depth = 2^ADDR_WIDTH)

### Module Hierarchy

| Module        | Description                                                        |
| ------------- | ------------------------------------------------------------------ |
| `async_fifo`  | Top-level wrapper — instantiates and connects all sub-modules      |
| `fifo_mem`    | Dual-port RAM — synchronous write (gated by `wclken`), async read  |
| `wptr_full`   | Write pointer (Gray) + `wfull` flag + `wclken` generation          |
| `rptr_empty`  | Read pointer (Gray) + `rempty` flag                                |
| `sync`        | Generic 2-FF synchronizer, instantiated as `sync_r2w` & `sync_w2r`|

## Project Structure

```
async-fifo/
├── code/
│   ├── async_fifo.v       # Top-level module
│   ├── fifo_mem.v         # Dual-port RAM
│   ├── wptr_full.v        # Write pointer + full flag + wclken
│   ├── rptr_empty.v       # Read pointer + empty flag
│   └── sync.v             # 2-FF synchronizer
├── testbench/
│   └── async_fifo_tb.v    # Comprehensive testbench
├── docs/
│   └── async_fifo_architecture.png
├── .gitignore
└── README.md
```

## Parameters

| Parameter    | Default | Description                        |
| ------------ | ------- | ---------------------------------- |
| `DATA_WIDTH` | 8       | Width of each data word in bits    |
| `ADDR_WIDTH` | 4       | Address width (FIFO depth = 2^N)   |

## Port Descriptions

### Write Domain (wclk)

| Port     | Direction | Width        | Description                          |
| -------- | --------- | ------------ | ------------------------------------ |
| `wclk`   | Input     | 1            | Write clock                          |
| `wrst_n` | Input     | 1            | Active-low asynchronous write reset  |
| `winc`   | Input     | 1            | Write increment (write enable)       |
| `wdata`  | Input     | `DATA_WIDTH` | Data to write into FIFO              |
| `wfull`  | Output    | 1            | High when FIFO is full               |

### Read Domain (rclk)

| Port     | Direction | Width        | Description                          |
| -------- | --------- | ------------ | ------------------------------------ |
| `rclk`   | Input     | 1            | Read clock                           |
| `rrst_n` | Input     | 1            | Active-low asynchronous read reset   |
| `rinc`   | Input     | 1            | Read increment (read enable)         |
| `rdata`  | Output    | `DATA_WIDTH` | Data read from FIFO                  |
| `rempty` | Output    | 1            | High when FIFO is empty              |

### Internal Signals

| Signal     | Description                                              |
| ---------- | -------------------------------------------------------- |
| `wptr`     | Gray-coded write pointer                                 |
| `rptr`     | Gray-coded read pointer                                  |
| `wq2_rptr` | Read pointer synchronized into the write clock domain    |
| `rq2_wptr` | Write pointer synchronized into the read clock domain    |
| `waddr`    | Binary write address to memory                           |
| `raddr`    | Binary read address from memory                          |
| `wclken`   | Write clock enable (`winc & ~wfull`), gates memory writes|

## Simulation

### Using Icarus Verilog

```bash
# Compile
iverilog -o async_fifo_tb.vvp \
    code/async_fifo.v \
    code/fifo_mem.v \
    code/wptr_full.v \
    code/rptr_empty.v \
    code/sync.v \
    testbench/async_fifo_tb.v

# Run
vvp async_fifo_tb.vvp

# View waveforms (optional)
gtkwave async_fifo_tb.vcd
```

### Using ModelSim / QuestaSim

```bash
vlib work
vlog code/*.v testbench/*.v
vsim -c async_fifo_tb -do "run -all; quit"
```

### Using Xilinx Vivado (Tcl)

```tcl
create_project async_fifo_sim ./vivado_proj -part xc7a35tcpg236-1
add_files code/
add_files -fileset sim_1 testbench/
launch_simulation
```

## Testbench Coverage

The testbench (`testbench/async_fifo_tb.v`) includes the following tests:

| Test | Description                                                       |
| ---- | ----------------------------------------------------------------- |
| 1    | Verifies `rempty` is asserted and `wfull` is de-asserted on reset |
| 2    | Basic sequential write followed by read with data integrity check |
| 3    | Fills the FIFO completely and verifies the `wfull` flag           |
| 4    | Drains the FIFO completely and verifies the `rempty` flag         |
| 5    | Concurrent read and write operations across clock domains         |
| 6    | Burst write followed by burst read at different clock speeds      |

A built-in scoreboard tracks every write and compares it against the corresponding read to detect data mismatches. A final summary reports total writes, reads, and error count.

## Customization

To change the FIFO dimensions, modify the parameters during instantiation:

```verilog
async_fifo #(
    .DATA_WIDTH (16),   // 16-bit data
    .ADDR_WIDTH (6)     // depth = 64
) u_my_fifo (
    .wclk   (wclk),
    .wrst_n (wrst_n),
    .winc   (winc),
    .wdata  (wdata),
    .wfull  (wfull),
    .rclk   (rclk),
    .rrst_n (rrst_n),
    .rinc   (rinc),
    .rdata  (rdata),
    .rempty (rempty)
);
```

## References

- C. E. Cummings, "Simulation and Synthesis Techniques for Asynchronous FIFO Design," SNUG 2002
- C. E. Cummings & P. Alfke, "Simulation and Synthesis Techniques for Asynchronous FIFO Design with Asynchronous Pointer Comparisons," SNUG 2002
- https://www.researchgate.net/publication/383129354_Design_and_implementation_of_asynchronous_FIFO 
