# Port contract — `imm_gen`

```systemverilog
module imm_gen import rv32i_pkg::*; (
  input  logic [31:0]          instr_i,
  input  logic [IMM_SEL_W-1:0] imm_sel_i,  //IMM_I, IMM_S, IMM_B, IMM_U, IMM_J
  output logic [XLEN-1:0]      imm_o
);
```

Combinational. Unused `imm_sel_i` values return zero.

