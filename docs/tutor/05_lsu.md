# Lesson 5 — Load/store unit (`rtl/common/lsu.sv`)

Roadmap stage 7, **[H]**. Run `/tutor lsu`.

## Port contract

```systemverilog
module lsu import rv32i_pkg::*; (
  //from the core
  input  logic [XLEN-1:0] addr_i,        //effective address (rs1 + imm), byte address
  input  logic [XLEN-1:0] store_data_i,  //rs2
  input  logic [2:0]      funct3_i,      //F3_LB ... F3_SW
  input  logic            is_load_i,
  input  logic            is_store_i,
  //to/from a 32-bit word-addressed memory
  output logic [XLEN-1:0] mem_addr_o,    //word aligned: {addr_i[31:2], 2'b00}
  output logic [XLEN-1:0] mem_wdata_o,   //store data shifted onto the right byte lanes
  output logic [3:0]      mem_wmask_o,   //one bit per byte lane, zero when not storing
  input  logic [XLEN-1:0] mem_rdata_i,   //whole aligned word
  //back to the core
  output logic [XLEN-1:0] load_data_o,   //extracted and sign/zero-extended
  output logic            misaligned_o   //half not 2-aligned, word not 4-aligned
);
```

Combinational. Memory is little-endian: byte 0 of a word is bits `[7:0]`.

## Sections

1. **Offset and alignment.** `offset = addr_i[1:0]`. Misaligned if a halfword has
   `offset[0]` set or a word has any offset bit set. Check question: RV32I allows
   misaligned accesses to be handled in hardware, trapped, or emulated. What does Spike do,
   and what will your cosim need to agree on? (We flag it and halt; Stage 14 will need to
   match.)
2. **Store byte mask.** SB: `4'b0001 << offset`. SH: `4'b0011 << offset`. SW: `4'b1111`.
   Zero when `!is_store_i`.
3. **Store data lanes.** Replicate the low byte/half across the word
   (`{4{store_data_i[7:0]}}`), and let the mask pick the lane. Check question: why is
   replication cheaper than shifting by `offset * 8`?
4. **Load extraction.** Select the byte or half at `offset`, then sign- or zero-extend by
   `funct3_i[2]`.

## Interview questions

1. Walk me through `SB x5, 3(x6)` at the byte-lane level.
2. Why does memory get a byte mask instead of a size and an offset?
3. What would change if memory returned data a cycle later (synchronous RAM)?
