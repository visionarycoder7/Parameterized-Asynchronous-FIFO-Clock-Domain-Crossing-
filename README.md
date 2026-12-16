# Parameterized Asynchronous FIFO (Clock Domain Crossing)

A parameterized, synthesizable RTL Asynchronous FIFO implemented in Verilog HDL. Built on Clifford Cummings' multi-clock FIFO architecture, this design uses Gray-code pointers and two-flip-flop (2-FF) synchronizers to safely transfer data across independent clock domains without metastability.

---

## Key Features
- **Parameterized Dimensions:** Configurable `DATA_WIDTH` (default: 8-bit) and `ADDR_WIDTH` (default: 4-bit, giving a 16-entry depth).
- **Metastability Protection:** Converts binary read/write pointers to Gray code (ensuring only 1 bit transitions per clock cycle) before crossing clock domains through 2-FF synchronizers.
- **Full & Empty Flag Logic:** Generates pessimistic `wfull` in the write clock domain and `rempty` in the read clock domain without combinational glitches.
- **Self-Checking Verification:** Includes an automated testbench with a reference scoreboard verifying burst writes, burst reads, and simultaneous randomized read/write stress tests across asynchronous clocks (100 MHz write vs. 40 MHz read).

---

## Repository Structure

```text
async-fifo-cdc/
├── rtl/
│   ├── async_fifo.v       # Top-level module connecting memory, pointers, and synchronizers
│   ├── fifomem.v          # Parameterized dual-port RAM storage array
│   ├── wptr_full.v        # Write binary/Gray pointer counter and wfull flag generation
│   ├── rptr_empty.v       # Read binary/Gray pointer counter and rempty flag generation
│   ├── sync_r2w.v         # 2-FF synchronizer (read pointer to write clock domain)
│   └── sync_w2r.v         # 2-FF synchronizer (write pointer to read clock domain)
├── tb/
│   └── async_fifo_tb.v    # Self-checking testbench with asynchronous clocks and scoreboard
├── docs/
│   └── waveform.png       # GTKWave simulation waveform screenshot
└── README.md
```

---

## Architecture Overview

1. **Dual-Port Memory (`fifomem.v`):** Writes `wdata` at `waddr` on `posedge wclk` when `winc && !wfull`, while providing asynchronous read access at `raddr`.
2. **Pointer Counters (`wptr_full.v` & `rptr_empty.v`):** Maintain $(N+1)$-bit binary and Gray-coded pointers. The extra MSB distinguishes between full and empty wrap-around conditions:
   - **Empty (`rempty`):** Asserted when the synchronized write Gray pointer equals the next read Gray pointer (`rgraynext == rq2_wptr`).
   - **Full (`wfull`):** Asserted when the top two MSBs of `wgraynext` are inverted relative to `wq2_rptr` while all lower bits match.
3. **CDC Synchronizers (`sync_r2w.v` & `sync_w2r.v`):** Two cascaded flip-flops per domain settle potential metastability before pointer comparison.

---

## Simulation & Verification

### Waveform
![Simulation Waveform](docs/waveform.png)

### How to Run Locally (Icarus Verilog + GTKWave)
```bash
# Compile RTL and testbench
iverilog -o sim.vvp rtl/async_fifo.v rtl/fifomem.v rtl/rptr_empty.v rtl/sync_r2w.v rtl/sync_w2r.v rtl/wptr_full.v tb/async_fifo_tb.v

# Run self-checking simulation
vvp sim.vvp

# Open waveform in GTKWave
gtkwave async_fifo.vcd
```

### Verification Scenarios Covered
- **Asynchronous Reset:** Verifies `rempty = 1` and `wfull = 0` upon reset release.
- **Full Boundary Condition:** Burst-writes 20 bytes into a 16-entry FIFO at 100 MHz (`wclk`) and confirms `wfull` blocks overflow writes.
- **Empty Boundary Condition:** Burst-reads all entries at 40 MHz (`rclk`) and confirms `rempty` prevents underflow reads.
- **Randomized CDC Stress Test:** Executes 100 cycles of concurrent randomized read/write bursts with a reference scoreboard checking data integrity (`0 errors`).
