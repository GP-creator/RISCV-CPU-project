# Port contract — `decoder`

```systemverilog
module decoder import rv32i_pkg::*; (
  input  logic [31:0] instr_i,
  output ctrl_t       ctrl_o
);
```

An illegal instruction must produce `reg_we = mem_re = mem_we = is_branch = is_jal =
is_jalr = halt = 0` and `illegal = 1`, so a bad instruction can never change state.

`ctrl_t` is a packed struct in `rv32i_pkg.sv`, added in the same stage as the decoder.
