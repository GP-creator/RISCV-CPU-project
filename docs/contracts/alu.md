# Port contract — `alu`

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

