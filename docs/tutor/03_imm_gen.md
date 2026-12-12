# Lesson 3 — Immediate generator (`rtl/common/imm_gen.sv`)

Roadmap stage 5, **[H]**. Run `/tutor imm_gen`.

## Port contract

```systemverilog
module imm_gen import rv32i_pkg::*; (
  input  logic [31:0]          instr_i,
  input  logic [IMM_SEL_W-1:0] imm_sel_i,  //IMM_I, IMM_S, IMM_B, IMM_U, IMM_J
  output logic [XLEN-1:0]      imm_o
);
```

Combinational. Unused `imm_sel_i` values return zero.

## Before writing anything

Draw the five formats from the spec (Volume I, "Immediate Encoding Variants") on paper,
bit by bit. Notice that `instr[31]` is **always** the sign bit. That's deliberate: sign
extension can start before decode finishes. That is why B and J look scrambled.

## Sections

1. **I and S.** I is `instr[31:20]`. S is split: `{instr[31:25], instr[11:7]}`. Both
   sign-extend from bit 11. Check question: why did the ISA designers split the S
   immediate instead of keeping it contiguous like I? (Answer involves where `rd` lives.)
2. **U.** `{instr[31:12], 12'b0}`. No sign extension needed. Why?
3. **B.** 13-bit immediate, bit 0 is always 0. Bits: `[12|10:5]` in `instr[31:25]`,
   `[4:1|11]` in `instr[11:7]`. Write it as one concatenation. Check question: what's the
   branch range in bytes?
4. **J.** 21-bit immediate, bit 0 is 0. `[20|10:1|11|19:12]` in `instr[31:12]`.
5. **Mux.** `unique case` on `imm_sel_i`, default zero.

**Common bug.** Getting a bit index off by one in B or J. It passes every test where that
bit happens to be zero. The testbench encodes immediates from random offsets and decodes
them back, so it catches this, but think about how you'd catch it without a testbench.

## Interview questions

1. Why is the sign bit always `instr[31]`?
2. Why do branch offsets skip bit 0, and what changes if you support compressed
   instructions?
3. How would you check this module exhaustively instead of by random testing?
