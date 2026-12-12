# Lesson 6 — Decoder (`rtl/common/decoder.sv`)

Roadmap stage 8, **[H]**. Run `/tutor decoder`.

## Section 0 — add the control bundle to the package (you write this too)

Add a packed struct to `rv32i_pkg.sv` so the decoder output travels through the pipeline
registers as one signal. The field names are the contract the testbench uses:

```systemverilog
typedef struct packed {
  logic [ALU_OP_W-1:0]   alu_op;
  logic [OP_A_SEL_W-1:0] op_a_sel;
  logic [OP_B_SEL_W-1:0] op_b_sel;
  logic [IMM_SEL_W-1:0]  imm_sel;
  logic [WB_SEL_W-1:0]   wb_sel;
  logic                  reg_we;     //writes rd (the core still suppresses rd = x0)
  logic                  mem_re;     //load
  logic                  mem_we;     //store
  logic                  is_branch;
  logic                  is_jal;
  logic                  is_jalr;
  logic                  rs1_used;   //for the hazard unit: avoid false stalls
  logic                  rs2_used;
  logic                  halt;       //ECALL or EBREAK
  logic                  illegal;
} ctrl_t;
```

Check question: why does the hazard unit need `rs1_used` and `rs2_used`? Name an
instruction whose `rs2` field holds an immediate bit.

## Port contract

```systemverilog
module decoder import rv32i_pkg::*; (
  input  logic [31:0] instr_i,
  output ctrl_t       ctrl_o
);
```

An illegal instruction must produce `reg_we = mem_re = mem_we = is_branch = is_jal =
is_jalr = halt = 0` and `illegal = 1`, so a bad instruction can never change state.

## Sections

1. **Safe defaults.** First line of the `always_comb`: assign every field a safe value
   (`ctrl_o = '0;` then set `illegal = 1`). Every opcode arm then only sets what it needs.
   Check question: why does this pattern prevent latches?
2. **U and J types** (LUI, AUIPC, JAL). Use the `OP_A_ZERO` trick from the package for LUI.
3. **I-type ALU** (OP-IMM). Force `alu_op[3]` low except for SRAI. Check that the funct7
   bits of SLLI/SRLI/SRAI are legal.
4. **R-type** (OP). `alu_op = {instr[30], funct3}`, legal only for `F7_DEFAULT`, or
   `F7_ALT` with ADD/SRL funct3.
5. **Loads, stores, branches, JALR.** Reserved funct3 values are illegal.
6. **MISC-MEM and SYSTEM.** FENCE is a NOP. ECALL and EBREAK set `halt`; anything else in
   SYSTEM is illegal for us.
7. **Low two bits.** Anything without `instr[1:0] == 2'b11` is illegal.

## Interview questions

1. How does your decoder handle an encoding it doesn't recognize, and why does it matter?
2. Why pass a struct through the pipeline instead of individual wires? What's the cost?
3. How would you verify the decoder exhaustively? (2^32 is too many. What's the smaller
   space that actually matters?)
