# Port contract — `branch_unit`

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

