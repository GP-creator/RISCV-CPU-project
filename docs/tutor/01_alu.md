# Lesson 1 — ALU (`rtl/common/alu.sv`)

Roadmap stage 3, **[H]**. Skeleton and testbench already exist. Run `/tutor alu`.

## Port contract (fixed: the testbench and the decoder depend on it)

```systemverilog
module alu import rv32i_pkg::*; (
  input  logic [XLEN-1:0]     a_i,
  input  logic [XLEN-1:0]     b_i,
  input  logic [ALU_OP_W-1:0] op_i,
  output logic [XLEN-1:0]     result_o
);
```

Purely combinational. Ten operations: `ALU_ADD, ALU_SUB, ALU_SLL, ALU_SLT, ALU_SLTU,
ALU_XOR, ALU_SRL, ALU_SRA, ALU_OR, ALU_AND`. Any other `op_i` value returns zero.

## Why the op encoding looks the way it does

Read the comment on `ALU_OP` in `rv32i_pkg.sv` before starting. The op code is
`{funct7[5], funct3}`, so for R-type instructions the decoder wires four instruction bits
straight into the ALU. That's why SUB is `4'b1000` and SRA is `4'b1101`: they're ADD and
SRL with `instr[30]` set.

## Section 1 — shift amount

**Concept.** RV32I shifts use only `b[4:0]`. Shifting a 32-bit value by 32 or more isn't
defined in the ISA, so the hardware ignores the upper bits. In SystemVerilog, `a << b`
with a 32-bit `b` would shift by the whole value, so `1 << 32'h20` is `0`, not `1`.

**Task.** Declare `logic [4:0] shamt;` and assign it from `b_i`.

**Check question.** For `SLLI x1, x2, 3`, the immediate field is 12 bits. Where do the
upper 7 bits of it go, and why doesn't the ALU care? (Hint: look at what SRAI puts there.)

## Section 2 — add and subtract

**Concept.** Two's complement subtraction is `a + ~b + 1`. Synthesis tools usually merge
`a + b` and `a - b` into one adder with an inverter and carry-in on `b`, but only if you
write it so they can see it. Writing it explicitly is a common interview topic: "how many
adders does your ALU have?"

**Task, version A.** `sum = a_i + b_i;` and `diff = a_i - b_i;` as two signals.

**Task, version B (after A passes).** One adder: a `sub` signal decoded from `op_i`,
`b_eff = sub ? ~b_i : b_i;`, then `a_i + b_eff + sub`. Make sure the widths of that last
expression are what you think they are, since `sub` is 1 bit.

**Check question.** Does `a - b` overflow in a way the CPU has to report? What does RISC-V
do about signed overflow on ADD, compared with x86 or ARM?

## Section 3 — set-less-than

**Concept.** `SLT` compares as signed, `SLTU` as unsigned. `32'hFFFF_FFFF` is −1 signed and
4,294,967,295 unsigned. In SystemVerilog, a comparison is signed only if **both** operands
are signed. `$signed(a) < b` is still an unsigned comparison.

**Task.** Produce `lt_signed` and `lt_unsigned` (1 bit each). Zero-extend to 32 bits in
the mux.

**Optional (worth knowing for interviews).** Derive `lt_signed` from the subtractor in
section 2 instead of a separate comparator: it's `diff[31]` XOR signed-overflow, where
overflow is `(a[31] != b[31]) && (diff[31] != a[31])`. Same for unsigned: it's the borrow
out. This is how a real ALU shares hardware. Keep the `$signed` version if you prefer, but
be able to explain the subtractor version on a whiteboard.

**Check question.** What do `SLT` and `SLTU` return for `a = 0x8000_0000`, `b = 0x0000_0001`?

## Section 4 — the result mux

**Concept.** One `always_comb` with a `unique case (op_i)`. Every op gets an arm, plus a
`default` that drives zero, so there is never a latch and never an X.

**The SRA trap.** `>>>` sign-fills only if the **expression** is signed, and
SystemVerilog decides signedness from the whole expression, operands *and* context. So:

```systemverilog
//toy example, not your ALU
logic [7:0] u;  logic s;
y = s ? ($signed(u) >>> 2) : u;   //u is unsigned, so the whole ?: is unsigned,
                                  //so >>> behaves like >>  (no sign fill)
```

In a `case` arm the context is just the assignment target, which is still unsigned. Work
out whether `result_o = $signed(a_i) >>> shamt;` is safe, and if you aren't sure, test it.
The randomized test hits SRA about 2,000 times with negative operands.

**Task.** Write the case. Then delete the `SKELETON ONLY` pragmas and the placeholder.

**Check question.** Why `unique case` rather than plain `case`? What does a simulator do
with `unique` that synthesis also cares about?

## Done when

- `make lint` clean, with the skeleton pragmas removed
- `make unit MOD=alu` passes for seeds 1, 2, and one of your choosing

## Interview questions

1. Walk me through how your ALU does subtraction. How many adders?
2. How is `SLT` different from `SLTU` in hardware, not just in Verilog?
3. Why does your ALU have no zero or carry flag outputs?
4. Why does the ALU op encoding match `{funct7[5], funct3}`?
5. What's on the critical path of this ALU, and what would you do if it were too slow?
6. How did you verify it, and how do you know the testbench itself is right?
