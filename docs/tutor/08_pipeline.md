# Lesson 8 — Five-stage pipeline (`rtl/pipeline/`)

Roadmap stages 19–22, **[H]**. Run `/tutor pipeline`. This is the part of the project an
interviewer will dig into hardest, so it's the part most worth writing yourself.

The pipeline keeps the same port contract as `core_sc` (so the SoC and cosim don't
change) and runs under the same regression from the first commit. Failing seeds are
expected at stage 19. Record them in the commit message and let the `triage` agent file
them; watching them disappear stage by stage is the point.

## Stage 19 — skeleton, no hazard handling

1. **Pipeline register structs.** One `typedef struct packed` per register (`if_id_t`,
   `id_ex_t`, `ex_mem_t`, `mem_wb_t`) inside `core_pipe.sv`. Each carries a `valid` bit,
   the `pc`, the `insn`, and whatever later stages need. Check question: why carry `insn`
   and `pc` all the way to WB? (Trace port.)
2. **Five stages**, each an `always_comb` block reading the register before it, and one
   `always_ff` updating all four registers.
3. **Retirement** happens in WB: `trace_o.valid = mem_wb.valid`.
4. Set the register file `WRITE_FIRST = 1`. Check question: what breaks without it?

Run `make regress`. Note which instruction patterns fail and why.

## Stage 20 — forwarding (`rtl/pipeline/forward_unit.sv`)

Add to the package:

```systemverilog
localparam int unsigned FWD_SEL_W = 2;
localparam logic [FWD_SEL_W-1:0] FWD_NONE   = 2'd0;  //register file value
localparam logic [FWD_SEL_W-1:0] FWD_EX_MEM = 2'd1;  //result one instruction ahead
localparam logic [FWD_SEL_W-1:0] FWD_MEM_WB = 2'd2;  //result two instructions ahead
```

Port contract:

```systemverilog
module forward_unit import rv32i_pkg::*; (
  input  logic [REG_ADDR_W-1:0] id_ex_rs1_i,
  input  logic [REG_ADDR_W-1:0] id_ex_rs2_i,
  input  logic [REG_ADDR_W-1:0] ex_mem_rd_i,
  input  logic                  ex_mem_reg_we_i,
  input  logic [REG_ADDR_W-1:0] mem_wb_rd_i,
  input  logic                  mem_wb_reg_we_i,
  output logic [FWD_SEL_W-1:0]  fwd_a_o,
  output logic [FWD_SEL_W-1:0]  fwd_b_o
);
```

Rules to get right, each with a check question:

- EX/MEM has priority over MEM/WB. Why? (Two older writers to the same register.)
- Never forward from a producer with `rd = x0`.
- The value forwarded from EX/MEM must be the value that *will be* written back. For JAL
  that's `pc + 4`, not the ALU result. Where do you compute it?

## Stage 21 — load-use hazard (`rtl/pipeline/hazard_unit.sv`)

```systemverilog
module hazard_unit import rv32i_pkg::*; (
  input  logic [REG_ADDR_W-1:0] if_id_rs1_i,
  input  logic [REG_ADDR_W-1:0] if_id_rs2_i,
  input  logic                  if_id_rs1_used_i,
  input  logic                  if_id_rs2_used_i,
  input  logic [REG_ADDR_W-1:0] id_ex_rd_i,
  input  logic                  id_ex_mem_re_i,
  input  logic                  redirect_i,      //taken branch or jump resolved in EX
  output logic                  pc_stall_o,
  output logic                  if_id_stall_o,
  output logic                  id_ex_flush_o,   //insert a bubble
  output logic                  if_id_flush_o
);
```

- Stall only when the dependent operand is actually used (`rs*_used`). Count the CPI you
  save on a program full of `LUI` and `JAL`.
- Load into x0 must not stall.

## Stage 22 — control hazards

Predict not-taken; resolve branches and jumps in EX; on `redirect_i` flush IF/ID and
ID/EX.

**The classic bug:** a load-use stall and a redirect in the same cycle. The instruction
being stalled in ID is on the wrong path. Which one wins, and why? Write the answer as a
comment above the priority logic before you write the logic.

## Interview questions

1. Draw the pipeline diagram for `lw x1,0(x2); add x3,x1,x4; sub x5,x3,x1`. Where are the
   stalls and which forwarding paths are used?
2. Why can't you forward a load result from EX/MEM?
3. What's your branch mispredict penalty? How would you reduce it?
4. A stall and a flush happen in the same cycle. What does your design do?
5. How did you find hazard bugs? Give me one real bug from your log and how it was caught.
