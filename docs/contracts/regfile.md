# Port contract — `regfile`

```systemverilog
module regfile import rv32i_pkg::*; #(
  parameter bit WRITE_FIRST = 1'b0  //1: a read of the register being written this
                                    //cycle returns the new value
) (
  input  logic                  clk_i,
  input  logic [REG_ADDR_W-1:0] rs1_addr_i,
  input  logic [REG_ADDR_W-1:0] rs2_addr_i,
  output logic [XLEN-1:0]       rs1_data_o,
  output logic [XLEN-1:0]       rs2_data_o,
  input  logic                  we_i,
  input  logic [REG_ADDR_W-1:0] rd_addr_i,
  input  logic [XLEN-1:0]       rd_data_i
);
```

Reads are combinational (asynchronous). The write happens on the rising edge. `x0` always
reads zero, whatever was written to it. No reset on the array.

Precise rules (the unit testbench checks exactly these):

- Writes happen when `we_i` is high, at the rising edge of `clk_i`. A write is not
  visible on a read port before that edge and is visible straight after it.
- `WRITE_FIRST = 0`: a read of the register being written in the same cycle returns the
  old value.
- `WRITE_FIRST = 1`: when `we_i && rd_addr_i == rsN_addr_i && rd_addr_i != 0`, read port
  N returns `rd_data_i` in the same cycle. With `we_i = 0` there is no bypass.
- `x0` reads zero on both ports in every case, including a same-cycle write to `x0`
  with `WRITE_FIRST = 1`.
- A register that has never been written may read any value.
