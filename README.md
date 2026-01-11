# RV32I 32-bit Single-Cycle RISC-V CPU (SystemVerilog)

This repository contains a **single-cycle implementation** of a 32-bit **RV32I CPU** written in **SystemVerilog**.  
It executes one instruction per clock cycle and serves as a baseline for pipelined CPU designs.

---

## 🔧 Architecture Overview
- **Architecture**: RV32I (Base Integer Instruction Set)
- **Datapath**: Single-cycle (fetch → decode → execute → memory → writeback in 1 cycle)
- **Clock Behavior**: Every instruction completes in a single rising edge.
- **Modules**:
  - `alu.sv` — performs arithmetic and logic operations  
  - `regfile.sv` — 32 general-purpose registers (x0–x31)  
  - `imm_gen.sv` — generates immediate values from instruction fields  
  - `ctrl_unit.sv` — instruction decoding and control signal generation  
  - `brc.sv` — branch comparator  
  - `lsu.sv` — load/store unit for data memory operations  
  - `instruction_memory.sv`, `memory.sv` — instruction & data memory storage  
  - `addsub32.sv` — 32-bit adder/subtractor unit  
  - `single_cycle.sv` — top-level design connecting all components  

---

## 📁 Folder Structure

| Folder | Description |
|---------|-------------|
| `00_src/` | RTL design files (SystemVerilog source) |
| `01_bench/` | Testbench and verification environment (`driver`, `scoreboard`, `tbench`) |
| `02_test/` | Test programs in HEX format (ISA-level tests) |
| `03_sim/` | Simulation setup (Makefile, filelist, Xcelium configuration) |
| `04_app/` | Application-level programs (LED, LCD demo for FPGA) |
| `05_results/` | Simulation and FPGA demonstration outputs |

---

## 🧪 Test Programs

Located in `02_test/`  
Example programs:
- `isa_1b.hex` — basic arithmetic and branch tests  
- `isa_4b.hex` — full RV32I instruction validation  

Each program is loaded into **instruction memory** during simulation to verify that all instructions are executed correctly.

---

## ⚙️ How to Run Simulation (Cadence Xcelium)

### Step 1: Move to simulation directory
cd 03_sim

### Step 2: Create filelist for Xcelium
make create_filelist

### Step 3: Run simulation
make sim

After successful compilation, the terminal will display:
PIPELINE - ISA tests
add.....PASS
sub.....PASS
and.....PASS
...
END of ISA tests
If all instructions show PASS, the CPU is functionally correct.

### Step 4: View waveform (optional, for debugging)
Launch SimVision GUI to inspect signals:
make gui
make wave

### Step 5: Clean all generated files
Remove compilation outputs, logs, and temporary files:
make clean

## 💡 FPGA Application Demos (04_app)
| Program       | Description                                                                  |
| ------------- | ---------------------------------------------------------------------------- |
| `op_sw_calc`  | Performs arithmetic operation based on switch input and shows result on LEDs |
| `lcd_dec_sw8` | Displays the 8-bit switch value (SW[7:0]) on the 7-segment LCD               |
Each .s file (assembly) is assembled into a .hex file and loaded into the instruction memory for hardware testing on the DE2 board.

## 📸 Results (05_results)
🔹 Simulation Results (server)
All ISA test programs passed:
sever_pass_a — terminal output screenshot
sever_pass_b — additional verification log
🔹 FPGA DE2 Kit Results
lcd — image showing correct LCD output display
sw_led — video demonstrating LED + LCD functionality when switches are toggled

## 🧠 Supported Instructions (RV32I Subset)
| Type       | Instructions                                         |
| ---------- | ---------------------------------------------------- |
| R-type     | ADD, SUB, AND, OR, XOR, SLT, SLTU, SLL, SRL, SRA     |
| I-type     | ADDI, ANDI, ORI, XORI, SLTI, SLTIU, SLLI, SRLI, SRAI |
| Branch     | BEQ, BNE, BLT, BGE, BLTU, BGEU                       |
| Load/Store | LW, LH, LHU, LB, LBU, SW, SH, SB                     |
| Jump       | JAL, JALR                                            |
| U-type     | LUI, AUIPC                                           |

## 🧰 Tools Used
Language: SystemVerilog
Simulator: Cadence Xcelium + SimVision
Assembler: RARS / custom assembler for RV32I
FPGA Toolchain: Intel Quartus Prime (DE2 board)

## 🧑‍💻 Author
Nguyễn Đình Trọng Khôi
