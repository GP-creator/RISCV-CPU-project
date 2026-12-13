# Port contract — `core_sc`

```systemverilog
module core_sc import rv32i_pkg::*; #(
  parameter logic [XLEN-1:0] RESET_PC = 32'h8000_0000  //matches Spike and riscv-tests
) (
  input  logic            clk_i,
  input  logic            rst_ni,
  //instruction memory (combinational read)
  output logic [XLEN-1:0] imem_addr_o,
  input  logic [31:0]     imem_rdata_i,
  //data memory (combinational read, write on clock edge)
  output logic [XLEN-1:0] dmem_addr_o,
  output logic [XLEN-1:0] dmem_wdata_o,
  output logic [3:0]      dmem_wmask_o,
  input  logic [XLEN-1:0] dmem_rdata_i,
  //status
  output logic            halt_o,     //ECALL/EBREAK retired, or illegal/misaligned
  output trace_t          trace_o
);
```

`trace_t` lives in `rv32i_pkg.sv` and reports one retired instruction per cycle. Both
cores drive it, and co-simulation compares it against Spike field by field:

```systemverilog
typedef struct packed {
  logic                  valid;      //one instruction retired this cycle
  logic [XLEN-1:0]       pc;
  logic [31:0]           insn;
  logic [REG_ADDR_W-1:0] rd;         //0 if no register write
  logic [XLEN-1:0]       rd_wdata;   //0 if rd == 0
  logic [XLEN-1:0]       mem_addr;   //byte address, 0 if no memory access
  logic [XLEN-1:0]       mem_wdata;  //lane-shifted store data
  logic [3:0]            mem_wmask;  //0 if not a store
} trace_t;
```
