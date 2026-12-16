//decoder - RV32I instruction decoder
//
//turns one 32-bit instruction into the control
//bundle (ctrl_t) that steers the datapath. starts
//from "illegal, does nothing" and each legal case
//switches on only what it needs, so an encoding
//it doesn't recognise can never change state


module decoder
  import rv32i_pkg::*;
(
  input  logic [31:0] instr_i,
  output ctrl_t       ctrl_o
);

  //section 1: instruction fields
  logic [6:0]  opcode;
  logic [2:0]  funct3;
  logic [6:0]  funct7;
  logic [4:0]  rd;
  logic [4:0]  rs1;
  logic [11:0] imm12;
  assign opcode = instr_i[6:0];
  assign rd     = instr_i[11:7];
  assign funct3 = instr_i[14:12];
  assign rs1    = instr_i[19:15];
  assign funct7 = instr_i[31:25];
  assign imm12  = instr_i[31:20];

  //section 2: legality checks
  //one flag per rule that isn't just "opcode
  //matches". each is checked inside its case
  logic load_ok;    //LB LH LW LBU LHU
  logic store_ok;   //SB SH SW
  logic branch_ok;  //not funct3 010 or 011
  logic shift_ok;   //SLLI/SRLI/SRAI funct7
  logic opimm_ok;   //OP-IMM: shifts need shift_ok
  logic op_ok;      //R-type funct7
  logic system_ok;  //exactly ECALL or EBREAK

  assign load_ok  = (funct3 == F3_LB)
                 || (funct3 == F3_LH)
                 || (funct3 == F3_LW)
                 || (funct3 == F3_LBU)
                 || (funct3 == F3_LHU);
  assign store_ok = (funct3 == F3_SB)
                 || (funct3 == F3_SH)
                 || (funct3 == F3_SW);
  assign branch_ok = (funct3 != 3'b010)
                  && (funct3 != 3'b011);
  assign shift_ok  = (funct7 == F7_DEFAULT)
                  || ((funct7 == F7_ALT)
                      && (funct3 == F3_SRL_SRA));
  assign opimm_ok  = ((funct3 != F3_SLL)
                      && (funct3 != F3_SRL_SRA))
                  || shift_ok;
  assign op_ok     = (funct7 == F7_DEFAULT)
                  || ((funct7 == F7_ALT)
                      && ((funct3 == F3_ADD_SUB)
                       || (funct3 == F3_SRL_SRA)));
  assign system_ok = (funct3 == F3_PRIV)
                  && (rd == REG_ZERO)
                  && (rs1 == REG_ZERO)
                  && ((imm12 == IMM12_ECALL)
                   || (imm12 == IMM12_EBRK));

  always_comb begin
    //section 3: safe defaults
    //all zero (nothing writes, nothing jumps) and
    //marked illegal. a legal case clears illegal
    ctrl_o         = '0;
    ctrl_o.illegal = 1'b1;

    unique case (opcode)
      //section 4: U and J types
      OPCODE_LUI: begin      //rd = 0 + imm
        ctrl_o.illegal  = 1'b0;
        ctrl_o.reg_we   = 1'b1;
        ctrl_o.op_a_sel = OP_A_ZERO;
        ctrl_o.op_b_sel = OP_B_IMM;
        ctrl_o.imm_sel  = IMM_U;
        ctrl_o.alu_op   = ALU_ADD;
        ctrl_o.wb_sel   = WB_ALU;
      end
      OPCODE_AUIPC: begin    //rd = pc + imm
        ctrl_o.illegal  = 1'b0;
        ctrl_o.reg_we   = 1'b1;
        ctrl_o.op_a_sel = OP_A_PC;
        ctrl_o.op_b_sel = OP_B_IMM;
        ctrl_o.imm_sel  = IMM_U;
        ctrl_o.alu_op   = ALU_ADD;
        ctrl_o.wb_sel   = WB_ALU;
      end
      OPCODE_JAL: begin      //rd = pc + 4, jump
        ctrl_o.illegal  = 1'b0;
        ctrl_o.is_jal   = 1'b1;
        ctrl_o.reg_we   = 1'b1;
        ctrl_o.op_a_sel = OP_A_PC;
        ctrl_o.op_b_sel = OP_B_IMM;
        ctrl_o.imm_sel  = IMM_J;
        ctrl_o.alu_op   = ALU_ADD;
        ctrl_o.wb_sel   = WB_PC4;
      end

      //section 5: jumps and branches
      OPCODE_JALR: begin
        if (funct3 == 3'b000) begin
          ctrl_o.illegal  = 1'b0;
          ctrl_o.is_jalr  = 1'b1;
          ctrl_o.reg_we   = 1'b1;
          ctrl_o.rs1_used = 1'b1;
          ctrl_o.op_a_sel = OP_A_RS1;
          ctrl_o.op_b_sel = OP_B_IMM;
          ctrl_o.imm_sel  = IMM_I;
          ctrl_o.alu_op   = ALU_ADD;
          ctrl_o.wb_sel   = WB_PC4;
        end
      end
      OPCODE_BRANCH: begin   //ALU makes the target
        if (branch_ok) begin
          ctrl_o.illegal   = 1'b0;
          ctrl_o.is_branch = 1'b1;
          ctrl_o.rs1_used  = 1'b1;
          ctrl_o.rs2_used  = 1'b1;
          ctrl_o.op_a_sel  = OP_A_PC;
          ctrl_o.op_b_sel  = OP_B_IMM;
          ctrl_o.imm_sel   = IMM_B;
          ctrl_o.alu_op    = ALU_ADD;
        end
      end

      //section 6: loads and stores
      OPCODE_LOAD: begin     //addr = rs1 + imm
        if (load_ok) begin
          ctrl_o.illegal  = 1'b0;
          ctrl_o.mem_re   = 1'b1;
          ctrl_o.reg_we   = 1'b1;
          ctrl_o.rs1_used = 1'b1;
          ctrl_o.op_a_sel = OP_A_RS1;
          ctrl_o.op_b_sel = OP_B_IMM;
          ctrl_o.imm_sel  = IMM_I;
          ctrl_o.alu_op   = ALU_ADD;
          ctrl_o.wb_sel   = WB_MEM;
        end
      end
      OPCODE_STORE: begin    //data comes from rs2
        if (store_ok) begin
          ctrl_o.illegal  = 1'b0;
          ctrl_o.mem_we   = 1'b1;
          ctrl_o.rs1_used = 1'b1;
          ctrl_o.rs2_used = 1'b1;
          ctrl_o.op_a_sel = OP_A_RS1;
          ctrl_o.op_b_sel = OP_B_IMM;
          ctrl_o.imm_sel  = IMM_S;
          ctrl_o.alu_op   = ALU_ADD;
        end
      end

      //section 7: ALU instructions
      OPCODE_OP_IMM: begin
        //instr[30] is an immediate bit here, so it
        //only becomes alu_op[3] for SRLI/SRAI
        if (opimm_ok) begin
          ctrl_o.illegal  = 1'b0;
          ctrl_o.reg_we   = 1'b1;
          ctrl_o.rs1_used = 1'b1;
          ctrl_o.op_a_sel = OP_A_RS1;
          ctrl_o.op_b_sel = OP_B_IMM;
          ctrl_o.imm_sel  = IMM_I;
          ctrl_o.wb_sel   = WB_ALU;
          if (funct3 == F3_SRL_SRA) begin
            ctrl_o.alu_op = {funct7[5], funct3};
          end else begin
            ctrl_o.alu_op = {1'b0, funct3};
          end
        end
      end
      OPCODE_OP: begin       //alu_op wired straight
        if (op_ok) begin
          ctrl_o.illegal  = 1'b0;
          ctrl_o.reg_we   = 1'b1;
          ctrl_o.rs1_used = 1'b1;
          ctrl_o.rs2_used = 1'b1;
          ctrl_o.op_a_sel = OP_A_RS1;
          ctrl_o.op_b_sel = OP_B_RS2;
          ctrl_o.alu_op   = {funct7[5], funct3};
          ctrl_o.wb_sel   = WB_ALU;
        end
      end

      //section 8: FENCE and SYSTEM
      OPCODE_MISC_M: begin   //FENCE: a NOP here
        if ((funct3 == F3_FENCE)
            || (funct3 == F3_FENCE_I)) begin
          ctrl_o.illegal = 1'b0;
        end
      end
      OPCODE_SYSTEM: begin   //ECALL/EBREAK: halt
        if (system_ok) begin
          ctrl_o.illegal = 1'b0;
          ctrl_o.halt    = 1'b1;
        end
      end

      //anything else, including any encoding whose
      //low two bits aren't 11, stays illegal
      default: ;
    endcase
  end

endmodule
