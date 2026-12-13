# Port contract — `lsu`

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

