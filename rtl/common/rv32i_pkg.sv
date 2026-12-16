//rv32i_pkg - shared constant definitions for the RV32I implementation
//
//Every RTL module in the project imports this package, and both cores
//(single-cycle and pipelined) share it unchanged. It holds the instruction
//encoding constants taken straight from the RISC-V unprivileged spec, plus the
//project's own control encodings: the ALU operation code, the immediate format
//selector, and the three datapath mux selectors.
//
//Nothing here describes hardware. It exists so that no other file contains a
//bare magic number, and so that the decoder and the datapath cannot disagree
//about what a control code means.
//
//Scope: RV32I base integer set, machine mode only. No CSRs, no interrupts, no
//privilege levels, no M extension, no compressed instructions. Those exclusions
//are deliberate and the constants for them are intentionally absent.


package rv32i_pkg;

  //a constants package declares names for other files to use, so by construction it
  //never uses them itself and -Wall would flag every single one. The suppression is
  //scoped to this file only, an unused parameter inside a module still fails lint.
  /* verilator lint_off UNUSEDPARAM */

  //---------------------------------------------------------------------------
  //machine parameters
  //---------------------------------------------------------------------------

  localparam int unsigned XLEN = 32;

  //---------------------------------------------------------------------------
  //opcodes - instr[6:0]
  //
  //RV32I uses exactly these eleven. The low two bits are 2'b11 on all of them,
  //which is the marker for a 32-bit (non-compressed) instruction, we do not
  //implement the compressed extension, so anything without those bits set is
  //an illegal instruction rather than a shorter one.
  //---------------------------------------------------------------------------

  localparam logic [6:0] OPCODE_LUI    = 7'b0110111; //U-type, rd = imm
  localparam logic [6:0] OPCODE_AUIPC  = 7'b0010111; //U-type, rd = pc + imm
  localparam logic [6:0] OPCODE_JAL    = 7'b1101111; //J-type
  localparam logic [6:0] OPCODE_JALR   = 7'b1100111; //I-type
  localparam logic [6:0] OPCODE_BRANCH = 7'b1100011; //B-type
  localparam logic [6:0] OPCODE_LOAD   = 7'b0000011; //I-type
  localparam logic [6:0] OPCODE_STORE  = 7'b0100011; //S-type
  localparam logic [6:0] OPCODE_OP_IMM = 7'b0010011; //I-type register-immediate ALU
  localparam logic [6:0] OPCODE_OP     = 7'b0110011; //R-type register-register ALU
  localparam logic [6:0] OPCODE_MISC_M = 7'b0001111; //FENCE / FENCE.I - executed as a NOP
  localparam logic [6:0] OPCODE_SYSTEM = 7'b1110011; //ECALL / EBREAK - halt the simulation

  //---------------------------------------------------------------------------
  //ALU operation code
  //
  //Encoded as {funct7[5], funct3}. This is not arbitrary: for a register-register
  //instruction the ALU op is those four instruction bits wired straight through,
  //so the control path for OP is a bundle of wires instead of a lookup table.
  //funct7[5] is the single bit that distinguishes the two arithmetic pairs the
  //base ISA overloads onto one funct3 - ADD/SUB (funct3 000) and SRL/SRA
  //(funct3 101).
  //
  //The decoder still has work to do for the other formats, and all of it is
  //subtraction from that rule:
  //
  //*OP-IMM must force bit 3 low, because for ADDI the funct7 field does not exist
  //and instr[30] is just an immediate bit that may happen to be set. SRAI is the
  //one exception - it is the only shift-immediate that reads instr[30] as an
  //opcode bit, so the decoder passes it through there.
  //
  //*loads, stores, AUIPC, JAL, JALR and LUI all want a plain add, so they select
  //ALU_ADD regardless of what their funct3 field happens to contain.
  //
  //*branches are compared in the branch unit, not here, which leaves their ALU
  //free to compute the branch target instead.
  //---------------------------------------------------------------------------

  localparam int unsigned ALU_OP_W = 4;

  localparam logic [ALU_OP_W-1:0] ALU_ADD  = 4'b0000;
  localparam logic [ALU_OP_W-1:0] ALU_SLL  = 4'b0001;
  localparam logic [ALU_OP_W-1:0] ALU_SLT  = 4'b0010;
  localparam logic [ALU_OP_W-1:0] ALU_SLTU = 4'b0011;
  localparam logic [ALU_OP_W-1:0] ALU_XOR  = 4'b0100;
  localparam logic [ALU_OP_W-1:0] ALU_SRL  = 4'b0101;
  localparam logic [ALU_OP_W-1:0] ALU_OR   = 4'b0110;
  localparam logic [ALU_OP_W-1:0] ALU_AND  = 4'b0111;
  localparam logic [ALU_OP_W-1:0] ALU_SUB  = 4'b1000; //ADD  with instr[30] set
  localparam logic [ALU_OP_W-1:0] ALU_SRA  = 4'b1101; //SRL  with instr[30] set

  //---------------------------------------------------------------------------
  //funct3 - arithmetic (opcodes OP and OP-IMM)
  //
  //Kept separate from the ALU codes above even though the low three bits match,
  //because these name a field of the instruction word and those name a control
  //signal. They are equal by construction, not by coincidence, and the decoder
  //is the one place allowed to rely on that.
  //---------------------------------------------------------------------------

  localparam logic [2:0] F3_ADD_SUB = 3'b000;
  localparam logic [2:0] F3_SLL     = 3'b001;
  localparam logic [2:0] F3_SLT     = 3'b010;
  localparam logic [2:0] F3_SLTU    = 3'b011;
  localparam logic [2:0] F3_XOR     = 3'b100;
  localparam logic [2:0] F3_SRL_SRA = 3'b101;
  localparam logic [2:0] F3_OR      = 3'b110;
  localparam logic [2:0] F3_AND     = 3'b111;

  //---------------------------------------------------------------------------
  //funct7 - the only two values the base ISA defines
  //
  //Anything else in this field on an R-type instruction is an illegal encoding,
  //and the decoder flags it rather than quietly ignoring the bits.
  //---------------------------------------------------------------------------

  localparam logic [6:0] F7_DEFAULT = 7'b0000000; //ADD, SRL, and all the rest
  localparam logic [6:0] F7_ALT     = 7'b0100000; //SUB, SRA - bit 5 is the discriminator

  //---------------------------------------------------------------------------
  //funct3 - branches (opcode BRANCH)
  //
  //Bit 0 inverts the condition (BEQ/BNE, BLT/BGE, BLTU/BGEU) and bit 1 selects
  //unsigned comparison. The branch unit leans on that regularity, the constants
  //are here so the testbenches can name the conditions.
  //---------------------------------------------------------------------------

  localparam logic [2:0] F3_BEQ  = 3'b000;
  localparam logic [2:0] F3_BNE  = 3'b001;
  localparam logic [2:0] F3_BLT  = 3'b100;
  localparam logic [2:0] F3_BGE  = 3'b101;
  localparam logic [2:0] F3_BLTU = 3'b110;
  localparam logic [2:0] F3_BGEU = 3'b111;

  //---------------------------------------------------------------------------
  //funct3 - loads and stores
  //
  //Bits [1:0] give the access width (0 = byte, 1 = half, 2 = word) and bit 2
  //requests zero-extension instead of sign-extension on a load. Stores have no
  //extension to do, so they only use the low two bits and 3'b011..3'b111 are
  //illegal encodings there.
  //---------------------------------------------------------------------------

  localparam logic [2:0] F3_LB  = 3'b000;
  localparam logic [2:0] F3_LH  = 3'b001;
  localparam logic [2:0] F3_LW  = 3'b010;
  localparam logic [2:0] F3_LBU = 3'b100;
  localparam logic [2:0] F3_LHU = 3'b101;

  localparam logic [2:0] F3_SB = 3'b000;
  localparam logic [2:0] F3_SH = 3'b001;
  localparam logic [2:0] F3_SW = 3'b010;

  //---------------------------------------------------------------------------
  //SYSTEM and MISC-MEM
  //
  //ECALL and EBREAK share one opcode and one funct3, only instr[20] tells them
  //apart. Both halt the simulation here, so the core does not need to
  //distinguish them, but the decoder checks the whole encoding so that a
  //malformed SYSTEM instruction is reported as illegal instead of halting.
  //---------------------------------------------------------------------------

  localparam logic [2:0]  F3_PRIV     = 3'b000;
  localparam logic [11:0] IMM12_ECALL = 12'h000;
  localparam logic [11:0] IMM12_EBRK  = 12'h001;

  localparam logic [2:0] F3_FENCE   = 3'b000; //FENCE   - NOP, we have one hart and no cache
  localparam logic [2:0] F3_FENCE_I = 3'b001; //FENCE.I - NOP for the same reason

  //---------------------------------------------------------------------------
  //immediate format selector
  //
  //Drives imm_gen. R-type instructions have no immediate, they select IMM_I so
  //that the generator has a defined output rather than an X, and the operand
  //mux ignores it.
  //---------------------------------------------------------------------------

  localparam int unsigned IMM_SEL_W = 3;

  localparam logic [IMM_SEL_W-1:0] IMM_I = 3'd0; //instr[31:20], sign-extended
  localparam logic [IMM_SEL_W-1:0] IMM_S = 3'd1; //instr[31:25] and instr[11:7]
  localparam logic [IMM_SEL_W-1:0] IMM_B = 3'd2; //scrambled, implicit zero LSB
  localparam logic [IMM_SEL_W-1:0] IMM_U = 3'd3; //instr[31:12] << 12
  localparam logic [IMM_SEL_W-1:0] IMM_J = 3'd4; //scrambled, implicit zero LSB

  //---------------------------------------------------------------------------
  //operand A mux
  //
  //ZERO exists for LUI: it makes the upper immediate fall out of the same adder
  //as everything else instead of needing its own bypass path into writeback.
  //PC exists for AUIPC, JAL and branches, all of which want pc + imm.
  //---------------------------------------------------------------------------

  localparam int unsigned OP_A_SEL_W = 2;

  localparam logic [OP_A_SEL_W-1:0] OP_A_RS1  = 2'd0;
  localparam logic [OP_A_SEL_W-1:0] OP_A_PC   = 2'd1;
  localparam logic [OP_A_SEL_W-1:0] OP_A_ZERO = 2'd2;

  //---------------------------------------------------------------------------
  //operand B mux
  //---------------------------------------------------------------------------

  localparam int unsigned OP_B_SEL_W = 1;

  localparam logic [OP_B_SEL_W-1:0] OP_B_RS2 = 1'd0;
  localparam logic [OP_B_SEL_W-1:0] OP_B_IMM = 1'd1;

  //---------------------------------------------------------------------------
  //writeback mux
  //
  //PC4 is the link value for JAL and JALR. It is a separate source rather than
  //an ALU result because the ALU is already busy computing the jump target -
  //that is the whole reason this design needs no second adder.
  //---------------------------------------------------------------------------

  localparam int unsigned WB_SEL_W = 2;

  localparam logic [WB_SEL_W-1:0] WB_ALU = 2'd0;
  localparam logic [WB_SEL_W-1:0] WB_MEM = 2'd1;
  localparam logic [WB_SEL_W-1:0] WB_PC4 = 2'd2;

  //---------------------------------------------------------------------------
  //register file
  //---------------------------------------------------------------------------

  localparam int unsigned REG_ADDR_W = 5;
  localparam logic [REG_ADDR_W-1:0] REG_ZERO = 5'd0; //x0, hardwired to zero

  //---------------------------------------------------------------------------
  //pipeline forwarding select
  //
  //NONE is zero so a flushed or reset stage, which clears to '0, can never
  //forward by accident.
  //---------------------------------------------------------------------------

  localparam int unsigned FWD_SEL_W = 2;

  localparam logic [FWD_SEL_W-1:0] FWD_NONE   = 2'd0; //operand from the register file
  localparam logic [FWD_SEL_W-1:0] FWD_EX_MEM = 2'd1; //newest producer, one ahead
  localparam logic [FWD_SEL_W-1:0] FWD_MEM_WB = 2'd2; //producer two ahead

  /* verilator lint_on UNUSEDPARAM */

  //---------------------------------------------------------------------------
  //decoder control bundle
  //
  //fields are the ones decoder.sv drives and the cores read. every
  //state-changing bit is active high so '0 is a safe bubble, which is what the
  //pipeline flush and the illegal-instruction path both rely on.
  //---------------------------------------------------------------------------

  typedef struct packed {
    logic                  illegal;    //not a legal RV32I encoding
    logic                  reg_we;     //write rd
    logic                  mem_re;     //load
    logic                  mem_we;     //store
    logic                  is_branch;
    logic                  is_jal;
    logic                  is_jalr;
    logic                  halt;       //ECALL / EBREAK
    logic                  rs1_used;   //hazard unit ignores rs1 when low
    logic                  rs2_used;   //hazard unit ignores rs2 when low
    logic [OP_A_SEL_W-1:0] op_a_sel;
    logic [OP_B_SEL_W-1:0] op_b_sel;
    logic [IMM_SEL_W-1:0]  imm_sel;
    logic [ALU_OP_W-1:0]   alu_op;
    logic [WB_SEL_W-1:0]   wb_sel;
  } ctrl_t;

  //---------------------------------------------------------------------------
  //retirement trace
  //
  //one retired instruction per cycle, fixed by docs/contracts/core_sc.md.
  //both cores drive it and cosim compares it against Spike field by field.
  //---------------------------------------------------------------------------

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

endpackage
