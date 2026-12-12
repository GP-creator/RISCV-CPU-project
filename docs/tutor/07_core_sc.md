# Lesson 7 — Single-cycle core (`rtl/single_cycle/core_sc.sv`)

Roadmap stage 13, **[H]**. Run `/tutor core_sc`. Needs stages 3–8 done and the SoC from
stage 12 (agent-built) to run programs.

## Section 0 — the retirement trace struct (package)

Both cores report every retired instruction through the same struct. Co-simulation
(stage 14) compares this against Spike, so it is the most important interface in the
project. Add to `rv32i_pkg.sv`:

```systemverilog
typedef struct packed {
  logic                  valid;      //one instruction retired this cycle
  logic [XLEN-1:0]       pc;
  logic [31:0]           insn;
  logic [REG_ADDR_W-1:0] rd;         //0 if no register write
  logic [XLEN-1:0]       rd_wdata;   //0 if rd == 0
  logic [XLEN-1:0]       mem_addr;   //byte address, 0 if no memory access
  logic [XLEN-1:0]       mem_wdata;  //lane-shifted store data
  logic [3:0]            mem_wmask;  //0 if not a store
} trace_t;
```

## Port contract

```systemverilog
module core_sc import rv32i_pkg::*; #(
  parameter logic [XLEN-1:0] RESET_PC = 32'h8000_0000  //matches Spike and riscv-tests
) (
  input  logic            clk_i,
  input  logic            rst_ni,
  //instruction memory (combinational read)
  output logic [XLEN-1:0] imem_addr_o,
  input  logic [31:0]     imem_rdata_i,
  //data memory (combinational read, write on clock edge)
  output logic [XLEN-1:0] dmem_addr_o,
  output logic [XLEN-1:0] dmem_wdata_o,
  output logic [3:0]      dmem_wmask_o,
  input  logic [XLEN-1:0] dmem_rdata_i,
  //status
  output logic            halt_o,     //ECALL/EBREAK retired, or illegal/misaligned
  output trace_t          trace_o
);
```

## Sections

1. **Draw it first.** On paper: PC → imem → decoder/imm_gen/regfile → operand muxes → ALU
   → LSU → writeback mux → regfile, plus the next-PC mux. Label every select signal with
   the `ctrl_t` field that drives it. Show it to Claude before writing code.
2. **PC register and next-PC logic.** Sources: `pc + 4`, branch/JAL target (ALU result),
   JALR target (ALU result with bit 0 cleared). Check question: why does JALR clear bit 0,
   and why do branch targets not need it?
3. **Instantiate the leaves** and wire the decode stage.
4. **Operand muxes and execute.** Use the `OP_A_*` / `OP_B_*` selectors.
5. **Memory and writeback.** LSU between the core and `dmem_*`; WB mux with `WB_ALU`,
   `WB_MEM`, `WB_PC4`. Suppress the register write for illegal or misaligned instructions.
6. **Halt and the trace port.** Drive `trace_o` from the signals you already have. Make
   sure `rd_wdata` is exactly what was written to the register file.

## Interview questions

1. Walk me through `BEQ` from fetch to PC update.
2. Why doesn't a single-cycle core need forwarding?
3. What's the critical path, and roughly how does clock period compare to the pipeline?
4. Why compare a full trace with Spike instead of only checking a program's final output?
