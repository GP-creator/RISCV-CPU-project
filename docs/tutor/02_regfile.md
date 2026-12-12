# Lesson 2 — Register file (`rtl/common/regfile.sv`)

Roadmap stage 4, **[H]**. Run `/tutor regfile`.

## Port contract

```systemverilog
module regfile import rv32i_pkg::*; #(
  parameter bit WRITE_FIRST = 1'b0  //1: a read of the register being written this
                                    //cycle returns the new value
) (
  input  logic                  clk_i,
  input  logic [REG_ADDR_W-1:0] rs1_addr_i,
  input  logic [REG_ADDR_W-1:0] rs2_addr_i,
  output logic [XLEN-1:0]       rs1_data_o,
  output logic [XLEN-1:0]       rs2_data_o,
  input  logic                  we_i,
  input  logic [REG_ADDR_W-1:0] rd_addr_i,
  input  logic [XLEN-1:0]       rd_data_i
);
```

Reads are combinational (asynchronous). The write happens on the rising edge. `x0` always
reads zero, whatever was written to it. No reset on the array.

## Section 1 — storage and write port

**Concept.** 32 × 32 bits. You can store x0 or not; either way it must read zero. Not
storing it (`logic [XLEN-1:0] regs [1:31]`) saves 32 flops; storing it and gating the read
is simpler. Pick one and be ready to justify it.

**Task.** Declare the array and an `always_ff` write that ignores writes to x0.

**Check question.** Why don't we reset the register file? What does real software assume
about register contents at boot?

## Section 2 — read ports

**Task.** Two combinational reads, each forced to zero for address 0.

**Check question.** Why are register file reads usually combinational in a teaching
pipeline but often synchronous in an FPGA or ASIC design? What memory primitive does each
style map to?

## Section 3 — WRITE_FIRST bypass

**Concept.** In the five-stage pipeline, WB writes a register in the same cycle ID reads
it. Without a bypass, ID reads the old value. Real designs either write in the first half
of the cycle (the textbook "write then read") or add this bypass mux.

**Task.** Use a `generate if (WRITE_FIRST)` or a plain `if` on the parameter: when
`we_i && rd_addr_i == rsN_addr_i && rd_addr_i != 0`, return `rd_data_i`.

**Check question.** The single-cycle core doesn't need this. Why not?

## Interview questions

1. How does your design guarantee x0 is zero? Is there a cost?
2. What happens if the same register is written and read in one cycle, with and without
   the bypass?
3. How many read and write ports would a 2-wide superscalar core need? Why does that
   matter for area?
