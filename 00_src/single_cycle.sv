// ============================================================================
// File        : single_cycle.sv
// Module      : single_cycle
// Author      : NGUYEN DINH TRONG KHOI
// Date        : 2025-11-23
// Description : Top-level single-cycle RV32I CPU.
// ============================================================================

// =============================================================
// Single-cycle RV32I (Milestone 2) - top level
// =============================================================
module single_cycle (
  input  logic        i_clk,
  input  logic        i_reset,          // active-low toàn hệ
  output logic [31:0] o_pc_debug,
  output logic        o_insn_vld,

  // I/O memory-mapped
  output logic [31:0] o_io_ledr,
  output logic [31:0] o_io_ledg,
  output logic [6:0]  o_io_hex0,
  output logic [6:0]  o_io_hex1,
  output logic [6:0]  o_io_hex2,
  output logic [6:0]  o_io_hex3,
  output logic [6:0]  o_io_hex4,
  output logic [6:0]  o_io_hex5,
  output logic [6:0]  o_io_hex6,
  output logic [6:0]  o_io_hex7,
  output logic [31:0] o_io_lcd,
  input  logic [31:0] i_io_sw
);

  // ------------------------
  // PC & PC+4
  // ------------------------
  logic [31:0] pc, pc_next, pc_four;

  // pc_four = pc + 4
  addsub32 addsub_pc4 (
    .i_a(pc),
    .i_b(32'd4),
    .Cin(1'b0),
    .Cout(),
    .o_s(pc_four)
  );

  // Thanh ghi PC
  always_ff @(posedge i_clk or negedge i_reset) begin
    if (!i_reset) pc <= 32'h0000_0000;
    else          pc <= pc_next;
  end
  assign o_pc_debug = pc;

  // ------------------------
  // Instruction memory
  // ------------------------
  logic [31:0] instr;

  // Dùng đúng param (hoặc bỏ hẳn #(...) vì mặc định ADDR_WIDTH = 16)
  instruction_memory #(
    .ADDR_WIDTH(16)
  ) IMEM (
    .i_clk   (i_clk),
    .i_reset (!i_reset),          // theo comment của RAM
    .i_addr  (pc[15:0]),          // byte address
    .i_wdata (32'h0),
    .i_bmask (4'b0000),
    .i_wren  (1'b0),
    .o_rdata (instr)
  );

  // ------------------------
  // Control Unit
  // ------------------------
  logic        pc_sel, rd_wren, br_un, opa_sel, opb_sel, mem_wren;
  logic [3:0]  alu_op;
  logic [1:0]  wb_sel;
  logic [2:0]  mem_funct3;

  // Chỉ để hiển thị waveform (không ảnh hưởng datapath)
  logic [2:0] imm_sel;  // loại immediate
  logic [2:0] ld_en;    // loại load (phản ánh funct3 khi LOAD)

  // Tín hiệu so sánh nhánh từ BRC
  logic br_less, br_equal;

  ctrl_unit u_cu (
    .o_pc_sel   (pc_sel),
    .i_instr    (instr),
    .o_rd_wren  (rd_wren),
    .o_insn_vld (o_insn_vld),
    .o_br_un    (br_un),
    .i_br_less  (br_less),
    .i_br_equal (br_equal),
    .o_opa_sel  (opa_sel),
    .o_opb_sel  (opb_sel),
    .o_alu_op   (alu_op),
    .o_mem_wren (mem_wren),
    .o_wb_sel   (wb_sel),
    .o_lsu_funct3(mem_funct3)
  );

  // --------------------------------------------------
  // Drive các tín hiệu debug để tránh 'X'
  // --------------------------------------------------
  // imm_sel theo opcode
  always_comb begin
    unique case (instr[6:0])
      7'b0010011,          // I-type (ALU imm)
      7'b0000011,          // I-type (LOAD)
      7'b1100111: imm_sel = 3'b001; // I-type (JALR)
      7'b0100011: imm_sel = 3'b010; // S-type
      7'b1100011: imm_sel = 3'b011; // B-type
      7'b0010111,
      7'b0110111: imm_sel = 3'b100; // U-type (AUIPC/LUI)
      7'b1101111: imm_sel = 3'b101; // J-type (JAL)
      default:    imm_sel = 3'b000; // N/A
    endcase
  end
  // ld_en = funct3 khi là LOAD, ngược lại 000
  assign ld_en = (instr[6:0] == 7'b0000011) ? mem_funct3 : 3'b000;

  // ------------------------
  // Register file
  // ------------------------
  logic [4:0]  rs1_addr, rs2_addr, rd_addr;
  logic [31:0] rs1_data, rs2_data, rd_data;

  assign rs1_addr = instr[19:15];
  assign rs2_addr = instr[24:20];
  assign rd_addr  = instr[11:7];

  regfile RF (
    .i_clk      (i_clk),
    .i_reset    (!i_reset),   // regfile dùng reset active-high bên trong
    .i_rs1_addr (rs1_addr),
    .i_rs2_addr (rs2_addr),
    .o_rs1_data (rs1_data),
    .o_rs2_data (rs2_data),
    .i_rd_addr  (rd_addr),
    .i_rd_data  (rd_data),
    .i_rd_wren  (rd_wren)
  );

  // ------------------------
  // Immediate Generator
  // ------------------------
  logic [31:0] imm;
  imm_gen IG (
    .i_instr (instr),
    .o_imm   (imm)
  );

  // ------------------------
  // OPA/OPB mux
  // ------------------------
  logic [31:0] opa_mux, opb_mux;
  always_comb begin
    // opa_sel: 0 = rs1, 1 = PC
    opa_mux = (opa_sel) ? pc : rs1_data;
    // opb_sel: 0 = rs2, 1 = imm
    opb_mux = (opb_sel) ? imm : rs2_data;
  end

  // ------------------------
  // ALU
  // ------------------------
  logic [31:0] alu_data;
  alu u_alu (
    .i_op_a    (opa_mux),
    .i_op_b    (opb_mux),
    .i_alu_op  (alu_op),
    .o_alu_data(alu_data)
  );

  // ------------------------
  // BRC 
  // ------------------------
  brc u_brc (
    .i_rs1_data (rs1_data),
    .i_rs2_data (rs2_data),
    .i_br_un    (br_un),
    .o_br_less  (br_less),
    .o_br_equal (br_equal)
  );

  // ------------------------
  // LSU
  // ------------------------
  logic [31:0] ld_data;
  lsu u_lsu (
    .i_clk      (i_clk),
    .i_reset    (i_reset),
    .i_lsu_addr (alu_data),
    .i_st_data  (rs2_data),
    .i_lsu_wren (mem_wren),
    .o_ld_data  (ld_data),
    .o_io_ledr  (o_io_ledr),
    .o_io_ledg  (o_io_ledg),
    .o_io_hex0  (o_io_hex0),
    .o_io_hex1  (o_io_hex1),
    .o_io_hex2  (o_io_hex2),
    .o_io_hex3  (o_io_hex3),
    .o_io_hex4  (o_io_hex4),
    .o_io_hex5  (o_io_hex5),
    .o_io_hex6  (o_io_hex6),
    .o_io_hex7  (o_io_hex7),
    .o_io_lcd   (o_io_lcd),
    .i_io_sw    (i_io_sw),
    .i_funct3   (mem_funct3)   // funct3 từ control unit
  );

  // ------------------------
  // Writeback mux
  // ------------------------
  logic [31:0] wb_data;
  always_comb begin
    unique case (wb_sel)
      2'b00: wb_data = pc_four;   // PC+4
      2'b01: wb_data = alu_data;  // ALU
      2'b10: wb_data = ld_data;   // LOAD
      2'b11: wb_data = imm;       // LUI
      default: wb_data = 32'b0;
    endcase
  end
  assign rd_data = wb_data;

  // ------------------------
  // Next PC
  // ------------------------
  // pc_sel = 1: dùng ALU (branch/jump target), 0: tuần tự +4
  assign pc_next = (pc_sel) ? alu_data : pc_four;

endmodule
