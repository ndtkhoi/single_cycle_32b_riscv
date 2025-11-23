// ============================================================================
// File        : instruction_memory.sv
// Module      : instruction_memory
// Author      : NGUYEN DINH TRONG KHOI
// Date        : 2025-11-23
// Description : Instruction memory (ROM) for program storage.
// ============================================================================

module instruction_memory #(
  parameter int ADDR_WIDTH = 16   // byte address width (64 KB @ 4B/word -> 16K words)
) (
  input  logic                   i_clk,
  input  logic                   i_reset,     // active-low ở hệ thống, nhưng RAM không reset nội dung
  input  logic [ADDR_WIDTH-1:0]  i_addr,      // byte address
  input  logic [31:0]            i_wdata,
  input  logic [3:0]             i_bmask,     // 1: enable byte write
  input  logic                   i_wren,      // 1: write, 0: read
  output logic [31:0]            o_rdata
);
  // ---------------- Memory array (word-addressed) ----------------
  localparam int DEPTH = (1 << ADDR_WIDTH) >> 2;  // bytes -> words (compile-time)
  logic [31:0] mem [0:DEPTH-1];
`ifndef MEM_INIT_FILE
  `define MEM_INIT_FILE "./../02_test/isa_4b.hex"
`endif

/* synthesis translate_off */
  initial begin : mem_preload
    static string f = "";  // <--- thêm static để hết VARIST
    if ($value$plusargs("MEM_INIT_FILE=%s", f)) begin
      $display("[memory] Loading init file via plusarg: %s", f);
      $readmemh(f, mem);
    end else begin
      $display("[memory] Loading init file via `define: %s", `MEM_INIT_FILE);
      $readmemh(`MEM_INIT_FILE, mem);
    end
  end
/* synthesis translate_on */

  // ---------------- Asynchronous read ----------------
  wire [ADDR_WIDTH-1:2] word_addr = i_addr[ADDR_WIDTH-1:2];
  assign o_rdata = mem[word_addr];
  // ---------------- Synchronous write (byte-enable) ----------------
  always_ff @(posedge i_clk) begin
    if (i_wren) begin
      if (i_bmask[0]) mem[word_addr][7:0]   <= i_wdata[7:0];
      if (i_bmask[1]) mem[word_addr][15:8]  <= i_wdata[15:8];
      if (i_bmask[2]) mem[word_addr][23:16] <= i_wdata[23:16];
      if (i_bmask[3]) mem[word_addr][31:24] <= i_wdata[31:24];
    end
  end

endmodule

