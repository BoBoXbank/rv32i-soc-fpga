# RV32I Single-Cycle SoC on FPGA (Altera DE1)

A 32-bit RISC-V (RV32I subset) single-cycle processor written in Verilog, with instruction/data memory, a memory-mapped GPIO block and a C program that runs on it. The SoC runs on an Altera DE1 board (Cyclone II EP2C20F484C7) and drives a 4-digit up/down counter on the 7-segment displays.

Course project: *03603473 Digital Circuit Design with VHDL*, Computer Engineering and Informatics, Kasetsart University Sriracha Campus.

---

## Problem & Objective

Build a working computer from the gate level up and run real compiled C code on it:

- Implement an RV32I CPU datapath and control unit in Verilog.
- Connect it to memory and board I/O through an address decoder (memory-mapped I/O).
- Write firmware in C, compile it with the GNU RISC-V toolchain, and load it into instruction memory.
- Meet timing on real hardware: the design must pass static timing analysis at the target clock.

Target behaviour (lab sheet): a 4-digit decimal counter `0000–9999` on HEX3..HEX0. KEY0 counts up, KEY1 counts down (with wrap-around), KEY3 resets.

## System Architecture

```mermaid
flowchart LR
    CLK[CLOCK_50<br/>50 MHz] --> PLL[ALTPLL<br/>25 MHz]
    PLL --> RST[Reset sync<br/>PLL lock + KEY3]
    PLL --> CPU

    subgraph CPU[rv32i_core — single cycle]
        PC[PC] --> NPC[next_pc]
        CTRL[control<br/>main + ALU decoder]
        RF[regfile<br/>32 x 32-bit]
        IMM[imm_gen]
        ALU[ALU]
        RF --> ALU
        IMM --> ALU
        ALU --> NPC
    end

    IMEM[IMEM ROM<br/>256 words<br/>main.hex] -- instr --> CPU
    CPU -- pc --> IMEM
    CPU -- addr / wdata / we --> DEC[addr_decoder]
    DEC -- rdata --> CPU
    DEC --> DMEM[DMEM RAM<br/>64 words]
    DEC --> GPIO[gpio]
    GPIO --> LEDR[LEDR x10]
    GPIO --> HEX[hex7seg x4<br/>HEX0–HEX3]
    SW[SW x10] --> GPIO
    KEY[KEY0–KEY3] --> GPIO
```

### Memory map

| Base address | Device | Access |
|---|---|---|
| `0x0000_0000` | IMEM (program ROM, loaded from `main.hex`) | instruction port only |
| `0x1000_0000` | DMEM (data RAM) | read / write |
| `0x2000_0000` | GPIO | see below |
| other | unmapped | reads return `0xDEADBEEF` |

GPIO registers (`0x2000_0000` + offset):

| Offset | Register | Dir |
|---|---|---|
| `+0x00` | LED | W |
| `+0x04` | SW | R |
| `+0x08` | KEY (1 = pressed) | R |
| `+0x0C` / `+0x10` / `+0x14` / `+0x18` | HEX0 / HEX1 / HEX2 / HEX3 (4-bit digit each) | W |

### Supported instructions

`control.v` decodes this subset of RV32I; anything else raises the `illegal` flag:

| Type | Instructions |
|---|---|
| R | ADD SUB AND OR XOR SLT SLL SRL |
| I | ADDI ANDI ORI XORI SLTI SLLI SRLI, LW, JALR |
| S | SW |
| B | BEQ BNE |
| U | LUI |
| J | JAL |

## Engineering Decisions

| Decision | Reason |
|---|---|
| **Single-cycle datapath** | Simplest correct design for a first CPU: one instruction per clock, no hazards to handle. The cost is a long critical path (`pc → imem → regfile/ALU → regfile`), which limits the clock (see timing below). |
| **Memories built from logic, not block RAM** (`ramstyle = "logic"`) | A single-cycle CPU needs asynchronous (same-cycle) reads. Cyclone II block RAM reads are registered, so it would add a cycle. |
| **ISA guard in the build (`sw/check_isa.py`)** | GCC with `-march=rv32i` can emit instructions this core does not implement (BLT, BGEU, SLTU, AUIPC, LB, SH …). The script reads the disassembly and fails the build if any unsupported instruction appears, so a bad binary never reaches the board. |
| **BCD counter in firmware** | The CPU has no divide instruction, so splitting a binary number into decimal digits would be slow. The program keeps 4 separate BCD digits and does carry/borrow by hand using only `+1`, `-1` and `==`/`!=`. |
| **Edge detection on keys** (`pressed = now & (now ^ prev)`) | The main loop runs thousands of times per key press; counting only the 0→1 transition gives exactly one count per press. |
| **No initialized globals / const tables in C** | `.rodata`/`.data` would live in IMEM, which the data bus cannot read, and `crt0.S` does not copy `.data`. The linker script asserts this. Digit-to-segment decoding is done in hardware (`hex7seg.v`) instead. |
| **PLL clock + SDC constraints** | Clock comes from an ALTPLL (`CLOCK_50 × 1/2 = 25 MHz`). `SV32IO.sdc` declares `CLOCK_50` and uses `derive_pll_clocks` so TimeQuest analyzes the real CPU clock. |
| **Synchronous reset release** | Reset is held while the PLL is unlocked plus 15 clock cycles after lock; KEY3 passes through a 2-FF synchronizer so reset only changes on a clock edge. |

### Results

| Metric | Value | Source |
|---|---|---|
| Logic elements | 5,930 / 18,752 (32 %) | `docs/fit.summary.txt` |
| Registers | 3,164 | `docs/fit.summary.txt` |
| Setup slack at 25 MHz (Slow 85 °C) | +6.175 ns | `docs/sta.summary.txt` |
| Hold slack (Slow 85 °C) | +0.445 ns | `docs/sta.summary.txt` |
| Firmware size | 155 of 256 IMEM words | `sw/build.bat` output |
| Whole-SoC simulation | 16/16 checks pass (`tb_soc: PASS`) | `sim/tb_soc.v` on ModelSim-Altera |
| Max clock of the earlier LED version of the core | 36.957 MHz (setup slack +0.048 ns) | `docs/timing-sweep.md` |

`sim/tb_soc.v` presses the keys like a person (long presses spanning thousands of CPU loops) and checks all four 7-segment digits and the LEDs against values computed independently of the RTL, including wrap-around at `9999 → 0000` and `0000 → 9999`.

## Quick Start

Requirements: Quartus II 13.0 SP1 (Cyclone II support), ModelSim-Altera or Icarus Verilog, `riscv-none-elf-gcc` (or `riscv64-unknown-elf-gcc`), Python 3.

**1. Build the firmware** (optional — a prebuilt `main.hex` is included)

```bat
sw\build.bat
```

Expected output: `check_isa: OK`, `bin2hex: ... of 256 words used`, `build: done`.
For a different toolchain prefix: `set CROSS=riscv64-unknown-elf-` first.

**2. Simulate the whole SoC**

```bat
sim\sim_modelsim.bat      :: ModelSim-Altera
sim\sim.bat               :: Icarus Verilog
```

Expected last line: `tb_soc: PASS`.

**3. Compile and program the DE1**

1. Open `SV32IO.qpf` in Quartus II 13.0.
2. Processing → Start Compilation.
3. Check TimeQuest → Slow 85C Model → Setup Summary: the PLL clock (40 ns) must have positive slack.
4. Tools → Programmer → USB-Blaster, JTAG → `output_files/SV32IO.sof` → Start.

**4. Test on the board**

| Action | HEX3..HEX0 |
|---|---|
| After programming | `0000` |
| KEY0 × 3 | `0003` |
| KEY1 at `0000` | `9999` |
| KEY0 at `0009` | `0010` |
| KEY0 at `0099` | `0100` |
| KEY3 | `0000` |

## Repository layout

```
.
├── soc_top.v          # board top level: PLL, reset, CPU, memories, bus, GPIO
├── rv32i_core.v       # single-cycle datapath
├── control.v          # main decoder + ALU decoder
├── alu.v  regfile.v  imm_gen.v  next_pc.v
├── imem.v  dmem.v  addr_decoder.v  gpio.v  hex7seg.v
├── pll25.v  pll25.qip # ALTPLL generated with MegaWizard
├── SV32IO.qpf  SV32IO.qsf  SV32IO.sdc
├── main.hex           # firmware image loaded into IMEM
├── sw/                # C firmware, startup code, linker script, build + ISA check
├── sim/               # whole-SoC testbench and run scripts
└── docs/              # fit / timing summaries, clock sweep
```
