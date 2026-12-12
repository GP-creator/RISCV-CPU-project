# Lesson 4 — Branch unit (`rtl/common/branch_unit.sv`)

Roadmap stage 6, **[H]**. Run `/tutor branch_unit`.

## Port contract

```systemverilog
module branch_unit import rv32i_pkg::*; (
  input  logic [XLEN-1:0] rs1_i,
  input  logic [XLEN-1:0] rs2_i,
  input  logic [2:0]      funct3_i,  //F3_BEQ ... F3_BGEU from rv32i_pkg
  output logic            take_o     //condition true; the core ANDs this with is_branch
);
```

Combinational. Reserved funct3 values (`3'b010`, `3'b011`) return `take_o = 0`. The
decoder is what flags them illegal.

## Sections

1. **Three primitive comparisons.** `eq`, `lt` (signed), `ltu` (unsigned). Everything
   else is built from these. Check question: what does `BGE` mean in terms of `lt`?
2. **The six conditions.** A `unique case` on `funct3_i`. BNE, BGE, and BGEU are the
   inverses of BEQ, BLT, and BLTU. Notice that `funct3[0]` is exactly the "invert" bit.
   You can write it as a 3-way select on `funct3[2:1]` XOR `funct3[0]`. Try both versions
   and keep the one you can explain.
3. **Why this is separate from the ALU.** Write a two-line comment at the top of the file
   explaining it. (The ALU is busy computing `pc + imm` in the same cycle.)

## Interview questions

1. Why have a separate comparator instead of using the ALU's subtract?
2. Where does the branch get resolved in your pipeline, and what does that cost per
   mispredict?
3. How would you move branch resolution earlier, and what new hazard does that create?
