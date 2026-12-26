// Các hàm đổi lệnh hợp ngữ RV32I thành mã máy 32 bit.
// Ví dụ: ADD(3, 1, 2) nghĩa là  add x3, x1, x2
//        LW(1, 0, 8)  nghĩa là  lw  x1, 8(x0)

// ---- Khuôn dạng chung ----
function [31:0] R_TYPE(input [6:0] f7, input [4:0] rs2, rs1, input [2:0] f3, input [4:0] rd);
    R_TYPE = {f7, rs2, rs1, f3, rd, 7'b0110011};
endfunction
function [31:0] I_TYPE(input [11:0] imm, input [4:0] rs1, input [2:0] f3, input [4:0] rd, input [6:0] op);
    I_TYPE = {imm, rs1, f3, rd, op};
endfunction
function [31:0] S_TYPE(input [11:0] imm, input [4:0] rs2, rs1, input [2:0] f3);
    S_TYPE = {imm[11:5], rs2, rs1, f3, imm[4:0], 7'b0100011};
endfunction
function [31:0] B_TYPE(input [2:0] f3, input [4:0] rs1, rs2, input [12:0] nhay);
    B_TYPE = {nhay[12], nhay[10:5], rs2, rs1, f3, nhay[4:1], nhay[11], 7'b1100011};
endfunction

// ---- R-type: LENH(rd, rs1, rs2) ----
function [31:0] ADD (input [4:0] rd, rs1, rs2); ADD  = R_TYPE(7'h00, rs2, rs1, 3'd0, rd); endfunction
function [31:0] SUB (input [4:0] rd, rs1, rs2); SUB  = R_TYPE(7'h20, rs2, rs1, 3'd0, rd); endfunction
function [31:0] SLL (input [4:0] rd, rs1, rs2); SLL  = R_TYPE(7'h00, rs2, rs1, 3'd1, rd); endfunction
function [31:0] SLT (input [4:0] rd, rs1, rs2); SLT  = R_TYPE(7'h00, rs2, rs1, 3'd2, rd); endfunction
function [31:0] SLTU(input [4:0] rd, rs1, rs2); SLTU = R_TYPE(7'h00, rs2, rs1, 3'd3, rd); endfunction
function [31:0] XOR_(input [4:0] rd, rs1, rs2); XOR_ = R_TYPE(7'h00, rs2, rs1, 3'd4, rd); endfunction
function [31:0] SRL (input [4:0] rd, rs1, rs2); SRL  = R_TYPE(7'h00, rs2, rs1, 3'd5, rd); endfunction
function [31:0] SRA (input [4:0] rd, rs1, rs2); SRA  = R_TYPE(7'h20, rs2, rs1, 3'd5, rd); endfunction
function [31:0] OR_ (input [4:0] rd, rs1, rs2); OR_  = R_TYPE(7'h00, rs2, rs1, 3'd6, rd); endfunction
function [31:0] AND_(input [4:0] rd, rs1, rs2); AND_ = R_TYPE(7'h00, rs2, rs1, 3'd7, rd); endfunction

// ---- I-type: LENH(rd, rs1, hằng số) ----
function [31:0] ADDI (input [4:0] rd, rs1, input [11:0] imm); ADDI  = I_TYPE(imm, rs1, 3'd0, rd, 7'h13); endfunction
function [31:0] SLTI (input [4:0] rd, rs1, input [11:0] imm); SLTI  = I_TYPE(imm, rs1, 3'd2, rd, 7'h13); endfunction
function [31:0] SLTIU(input [4:0] rd, rs1, input [11:0] imm); SLTIU = I_TYPE(imm, rs1, 3'd3, rd, 7'h13); endfunction
function [31:0] XORI (input [4:0] rd, rs1, input [11:0] imm); XORI  = I_TYPE(imm, rs1, 3'd4, rd, 7'h13); endfunction
function [31:0] ORI  (input [4:0] rd, rs1, input [11:0] imm); ORI   = I_TYPE(imm, rs1, 3'd6, rd, 7'h13); endfunction
function [31:0] ANDI (input [4:0] rd, rs1, input [11:0] imm); ANDI  = I_TYPE(imm, rs1, 3'd7, rd, 7'h13); endfunction
function [31:0] SLLI (input [4:0] rd, rs1, sh); SLLI = I_TYPE({7'h00, sh}, rs1, 3'd1, rd, 7'h13); endfunction
function [31:0] SRLI (input [4:0] rd, rs1, sh); SRLI = I_TYPE({7'h00, sh}, rs1, 3'd5, rd, 7'h13); endfunction
function [31:0] SRAI (input [4:0] rd, rs1, sh); SRAI = I_TYPE({7'h20, sh}, rs1, 3'd5, rd, 7'h13); endfunction

// ---- Đọc bộ nhớ: LENH(rd, địa chỉ gốc, offset) ----
function [31:0] LB (input [4:0] rd, rs1, input [11:0] imm); LB  = I_TYPE(imm, rs1, 3'd0, rd, 7'h03); endfunction
function [31:0] LH (input [4:0] rd, rs1, input [11:0] imm); LH  = I_TYPE(imm, rs1, 3'd1, rd, 7'h03); endfunction
function [31:0] LW (input [4:0] rd, rs1, input [11:0] imm); LW  = I_TYPE(imm, rs1, 3'd2, rd, 7'h03); endfunction
function [31:0] LBU(input [4:0] rd, rs1, input [11:0] imm); LBU = I_TYPE(imm, rs1, 3'd4, rd, 7'h03); endfunction
function [31:0] LHU(input [4:0] rd, rs1, input [11:0] imm); LHU = I_TYPE(imm, rs1, 3'd5, rd, 7'h03); endfunction

// ---- Ghi bộ nhớ: LENH(thanh ghi dữ liệu, địa chỉ gốc, offset) ----
function [31:0] SB(input [4:0] rs2, rs1, input [11:0] imm); SB = S_TYPE(imm, rs2, rs1, 3'd0); endfunction
function [31:0] SH(input [4:0] rs2, rs1, input [11:0] imm); SH = S_TYPE(imm, rs2, rs1, 3'd1); endfunction
function [31:0] SW(input [4:0] rs2, rs1, input [11:0] imm); SW = S_TYPE(imm, rs2, rs1, 3'd2); endfunction

// ---- U-type, nhảy ----
function [31:0] LUI  (input [4:0] rd, input [19:0] imm); LUI   = {imm, rd, 7'h37}; endfunction
function [31:0] AUIPC(input [4:0] rd, input [19:0] imm); AUIPC = {imm, rd, 7'h17}; endfunction
function [31:0] JAL  (input [4:0] rd, input [20:0] nhay);
    JAL = {nhay[20], nhay[10:1], nhay[11], nhay[19:12], rd, 7'h6f};
endfunction
function [31:0] JALR(input [4:0] rd, rs1, input [11:0] imm); JALR = I_TYPE(imm, rs1, 3'd0, rd, 7'h67); endfunction

// ---- funct3 của 6 lệnh rẽ nhánh, dùng với B_TYPE ----
localparam [2:0] BEQ = 0, BNE = 1, BLT = 4, BGE = 5, BLTU = 6, BGEU = 7;

localparam [31:0] NOP  = 32'h0000_0013;   // addi x0, x0, 0
localparam [31:0] DUNG = 32'h0000_006f;   // jal x0, 0 : đứng tại chỗ, kết thúc chương trình
