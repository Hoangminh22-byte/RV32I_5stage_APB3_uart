`timescale 1ns/1ps
// Testbench cho CPU RV32I pipeline 5 tầng: 9 testcase.
// Mỗi testcase làm 3 bước:
//   1. nap(...)       : nạp một chương trình ngắn vào bộ nhớ lệnh
//   2. chay(n)        : nhả reset, cho CPU chạy n chu kỳ
//   3. kiem_tra(...)  : so sánh thanh ghi hoặc RAM với kết quả tính tay
module tb_cpu;
    `include "lenh_rv32i.svh"
    `include "kiem_tra.svh"

    reg  clk = 0, rst = 1;
    wire uart_tx;
    always #5 clk = ~clk;

    top_riscv dut (.clk(clk), .rst(rst), .uart_rx(1'b1), .uart_tx(uart_tx));

    // ---------- Nhìn vào bên trong CPU ----------
    function [31:0] x  (input integer i); x   = dut.T2.R32.regfile32[i]; endfunction  // thanh ghi xi
    function [31:0] ram(input integer i); ram = dut.T4.DM.RAM[i];        endfunction  // từ nhớ thứ i

    // Đếm các sự kiện của khối xử lý xung đột và bus trong lúc chạy.
    integer so_stall, so_fwdA_mem, so_fwdA_wb, so_fwdB_mem, so_fwdB_wb, so_psel, so_ghi_ram;
    always @(negedge clk) if (!rst) begin
        if (dut.lwStall)               so_stall    = so_stall + 1;
        if (dut.ForwardAE == 2'b10)    so_fwdA_mem = so_fwdA_mem + 1;
        if (dut.ForwardAE == 2'b01)    so_fwdA_wb  = so_fwdA_wb + 1;
        if (dut.ForwardBE == 2'b10)    so_fwdB_mem = so_fwdB_mem + 1;
        if (dut.ForwardBE == 2'b01)    so_fwdB_wb  = so_fwdB_wb + 1;
        if (dut.PSEL && !dut.PENABLE)  so_psel     = so_psel + 1;     // mỗi giao dịch APB có 1 pha SETUP
        if (dut.T4.DM.WE)              so_ghi_ram  = so_ghi_ram + 1;
    end

    // ---------- Nạp và chạy chương trình ----------
    integer n;                                       // số lệnh đã nạp
    task chuong_trinh_moi;
        integer i;
        begin
            @(negedge clk) rst = 1;
            for (i = 0; i < 64; i = i + 1) dut.T1.IM.I_MEM_BLOCK[i] = NOP;
            n = 0;
            so_stall = 0; so_psel = 0; so_ghi_ram = 0;
            so_fwdA_mem = 0; so_fwdA_wb = 0; so_fwdB_mem = 0; so_fwdB_wb = 0;
        end
    endtask
    task nap(input [31:0] lenh);
        begin dut.T1.IM.I_MEM_BLOCK[n] = lenh; n = n + 1; end
    endtask
    task chay(input integer so_chu_ky);
        begin
            nap(DUNG);
            @(negedge clk) rst = 0;
            repeat (so_chu_ky) @(negedge clk);
        end
    endtask

    // ================= CORE_01: reset, PC + 4, x0 =================
    task tc_reset_fetch;
        begin
            bat_dau_tc("CORE_01", "Reset va nap lenh");
            chuong_trinh_moi;
            nap(ADDI(0, 0, 5));                      // cố ghi 5 vào x0
            nap(ADD(1, 0, 0));                       // x1 = x0, phải bằng 0
            repeat (2) @(negedge clk);
            kiem_tra("PC khi reset", dut.T1.pccount.PC, 0);
            nap(DUNG);
            rst = 0;
            @(negedge clk) kiem_tra("PC sau 1 chu ky", dut.T1.pccount.PC, 4);
            @(negedge clk) kiem_tra("PC sau 2 chu ky", dut.T1.pccount.PC, 8);
            repeat (10) @(negedge clk);
            kiem_tra("x0 van bang 0", x(0), 0);
            kiem_tra("x1 = x0",       x(1), 0);
            rst = 1; #1;                             // reset khi đang chạy
            kiem_tra("PC khi reset giua chung", dut.T1.pccount.PC, 0);
            ket_thuc_tc;
        end
    endtask

    // ================= CORE_02: 10 lệnh R-type, 9 lệnh I-type =================
    task tc_alu_ops;
        begin
            bat_dau_tc("CORE_02", "Lenh so hoc va logic, x1 = -20, x2 = 6");
            chuong_trinh_moi;
            nap(ADDI(1, 0, -20));    nap(ADDI(2, 0, 6));
            nap(ADD (3, 1, 2));      nap(SUB (4, 1, 2));     nap(SLL (5, 1, 2));
            nap(SLT (6, 1, 2));      nap(SLTU(7, 1, 2));     nap(XOR_(8, 1, 2));
            nap(SRL (9, 1, 2));      nap(SRA (10, 1, 2));    nap(OR_ (11, 1, 2));
            nap(AND_(12, 1, 2));
            nap(ADDI(13, 1, 5));     nap(SLTI(14, 1, 5));    nap(SLTIU(15, 1, 5));
            nap(XORI(16, 1, 15));    nap(ORI (17, 1, 15));   nap(ANDI(18, 1, 15));
            nap(SLLI(19, 1, 2));     nap(SRLI(20, 1, 2));    nap(SRAI(21, 1, 2));
            chay(40);
            kiem_tra("add   -20 + 6",            x(3),  -14);
            kiem_tra("sub   -20 - 6",            x(4),  -26);
            kiem_tra("sll   -20 << 6",           x(5),  -1280);
            kiem_tra("slt   -20 < 6 co dau",     x(6),  1);
            kiem_tra("sltu  -20 < 6 khong dau",  x(7),  0);
            kiem_tra("xor   -20 ^ 6",            x(8),  32'hFFFF_FFEA);
            kiem_tra("srl   -20 >> 6",           x(9),  32'h03FF_FFFF);
            kiem_tra("sra   -20 >>> 6",          x(10), 32'hFFFF_FFFF);
            kiem_tra("or    -20 | 6",            x(11), 32'hFFFF_FFEE);
            kiem_tra("and   -20 & 6",            x(12), 4);
            kiem_tra("addi  -20 + 5",            x(13), -15);
            kiem_tra("slti  -20 < 5 co dau",     x(14), 1);
            kiem_tra("sltiu -20 < 5 khong dau",  x(15), 0);
            kiem_tra("xori  -20 ^ 15",           x(16), 32'hFFFF_FFE3);
            kiem_tra("ori   -20 | 15",           x(17), 32'hFFFF_FFEF);
            kiem_tra("andi  -20 & 15",           x(18), 12);
            kiem_tra("slli  -20 << 2",           x(19), -80);
            kiem_tra("srli  -20 >> 2",           x(20), 32'h3FFF_FFFB);
            kiem_tra("srai  -20 >>> 2",          x(21), -5);
            ket_thuc_tc;
        end
    endtask

    // ================= CORE_03: đọc, ghi bộ nhớ =================
    task tc_load_store;
        begin
            bat_dau_tc("CORE_03", "Doc, ghi bo nho, RAM[0] = 807FFF01");
            chuong_trinh_moi;
            nap(LUI(1, 20'h80800)); nap(ADDI(1, 1, -255));   // x1 = 0x807FFF01
            nap(SW(1, 0, 0));
            nap(LW (2, 0, 0));
            nap(LB (3, 0, 0)); nap(LB (4, 0, 1)); nap(LB (5, 0, 2)); nap(LB (6, 0, 3));
            nap(LBU(7, 0, 0)); nap(LBU(8, 0, 1)); nap(LBU(9, 0, 2)); nap(LBU(10, 0, 3));
            nap(LH (11, 0, 0)); nap(LH (12, 0, 2));
            nap(LHU(13, 0, 0)); nap(LHU(14, 0, 2));
            // Ghi từng byte vào RAM[1], từng nửa từ vào RAM[2]
            nap(ADDI(20, 0, 8'h11)); nap(ADDI(21, 0, 8'h22)); nap(ADDI(22, 0, 8'h33)); nap(ADDI(23, 0, 8'h44));
            nap(SB(20, 0, 4)); nap(SB(21, 0, 5)); nap(SB(22, 0, 6)); nap(SB(23, 0, 7));
            nap(SH(20, 0, 8)); nap(SH(21, 0, 10));
            nap(SW(1, 0, 12)); nap(SB(20, 0, 13));           // chỉ byte 1 của RAM[3] đổi
            chay(50);
            kiem_tra("sw, lw",         x(2),  32'h807F_FF01);
            kiem_tra("lb  offset 0",   x(3),  32'h0000_0001);
            kiem_tra("lb  offset 1",   x(4),  32'hFFFF_FFFF);
            kiem_tra("lb  offset 2",   x(5),  32'h0000_007F);
            kiem_tra("lb  offset 3",   x(6),  32'hFFFF_FF80);
            kiem_tra("lbu offset 0",   x(7),  32'h0000_0001);
            kiem_tra("lbu offset 1",   x(8),  32'h0000_00FF);
            kiem_tra("lbu offset 2",   x(9),  32'h0000_007F);
            kiem_tra("lbu offset 3",   x(10), 32'h0000_0080);
            kiem_tra("lh  offset 0",   x(11), 32'hFFFF_FF01);
            kiem_tra("lh  offset 2",   x(12), 32'hFFFF_807F);
            kiem_tra("lhu offset 0",   x(13), 32'h0000_FF01);
            kiem_tra("lhu offset 2",   x(14), 32'h0000_807F);
            kiem_tra("sb  4 byte",     ram(1), 32'h4433_2211);
            kiem_tra("sh  2 nua tu",   ram(2), 32'h0022_0011);
            kiem_tra("sb  chi doi 1 byte", ram(3), 32'h807F_1101);
            ket_thuc_tc;
        end
    endtask

    // ================= CORE_04: lui, auipc, jal, jalr =================
    task tc_jump_upper;
        begin
            bat_dau_tc("CORE_04", "lui, auipc, jal, jalr");
            chuong_trinh_moi;
            nap(LUI  (1, 20'hABCDE));                // địa chỉ 0
            nap(AUIPC(2, 20'h00001));                // 4 : x2 = 4 + 0x1000
            nap(JAL  (3, 12));                       // 8 : nhảy tới 20, x3 = 12
            nap(ADDI (31, 31, 1));                   // 12: bị nhảy qua
            nap(ADDI (31, 31, 1));                   // 16: bị nhảy qua
            nap(ADDI (5, 0, 37));                    // 20
            nap(JALR (6, 5, 0));                     // 24: 37 là số lẻ, phải nhảy tới 36, x6 = 28
            nap(ADDI (31, 31, 1));                   // 28: bị nhảy qua
            nap(ADDI (31, 31, 1));                   // 32: bị nhảy qua
            nap(AUIPC(7, 20'h00000));                // 36: x7 = PC = 36
            chay(30);
            kiem_tra("lui",                    x(1), 32'hABCD_E000);
            kiem_tra("auipc",                  x(2), 32'h0000_1004);
            kiem_tra("jal luu PC+4",           x(3), 12);
            kiem_tra("jalr luu PC+4",          x(6), 28);
            kiem_tra("jalr nhay toi 36",       x(7), 36);
            kiem_tra("lenh bi nhay qua",       x(31), 0);
            ket_thuc_tc;
        end
    endtask

    // ================= HAZ_01: chuyển tiếp MEM -> EX =================
    task tc_fwd_mem;
        begin
            bat_dau_tc("HAZ_01", "Chuyen tiep MEM -> EX");
            chuong_trinh_moi;
            nap(ADDI(5, 0, 2)); nap(ADDI(2, 0, 20)); nap(ADDI(3, 0, 22));
            nap(NOP); nap(NOP); nap(NOP);
            nap(ADD(1, 2, 3));                       // x1 = 42
            nap(SUB(4, 1, 5));                       // cần x1 ngay (toán hạng A)
            nap(ADD(6, 5, 4));                       // cần x4 ngay (toán hạng B)
            chay(25);
            kiem_tra("x1 = 20 + 22",            x(1), 42);
            kiem_tra("x4 = x1 - 2",             x(4), 40);
            kiem_tra("x6 = 2 + x4",             x(6), 42);
            kiem_tra("so lan ForwardAE = 10",   so_fwdA_mem, 1);
            kiem_tra("so lan ForwardBE = 10",   so_fwdB_mem, 1);
            kiem_tra("so chu ky dung",          so_stall, 0);
            ket_thuc_tc;
        end
    endtask

    // ================= HAZ_02: chuyển tiếp WB -> EX, ưu tiên MEM =================
    task tc_fwd_wb_prio;
        begin
            bat_dau_tc("HAZ_02", "Chuyen tiep WB -> EX va uu tien MEM");
            chuong_trinh_moi;
            nap(ADDI(5, 0, 2)); nap(ADDI(2, 0, 20)); nap(ADDI(3, 0, 22));
            nap(NOP); nap(NOP); nap(NOP);
            nap(ADD(1, 2, 3)); nap(NOP); nap(SUB(4, 1, 5));     // cách 1 lệnh: lấy từ WB (A)
            nap(ADD(8, 2, 3)); nap(NOP); nap(ADD(9, 5, 8));     // cách 1 lệnh: lấy từ WB (B)
            chay(30);
            kiem_tra("x4 = x1 - 2",             x(4), 40);
            kiem_tra("x9 = 2 + x8",             x(9), 44);
            kiem_tra("so lan ForwardAE = 01",   so_fwdA_wb, 1);
            kiem_tra("so lan ForwardBE = 01",   so_fwdB_wb, 1);

            // Hai lệnh liền nhau cùng ghi x1: phải lấy giá trị mới nhất (222)
            chuong_trinh_moi;
            nap(ADDI(1, 0, 111)); nap(ADDI(1, 0, 222)); nap(ADD(6, 1, 0));
            nap(ADDI(1, 0, 333)); nap(ADDI(1, 0, 444)); nap(ADD(7, 0, 1));
            chay(20);
            kiem_tra("uu tien MEM, toan hang A", x(6), 222);
            kiem_tra("uu tien MEM, toan hang B", x(7), 444);
            ket_thuc_tc;
        end
    endtask

    // ================= HAZ_03: load-use, dừng đúng 1 chu kỳ =================
    task tc_load_use_stall;
        begin
            bat_dau_tc("HAZ_03", "Load-use, RAM[0] = 42, x2 = 8");
            chuong_trinh_moi;
            dut.T4.DM.RAM[0] = 42;
            nap(ADDI(2, 0, 8)); nap(LW(1, 0, 0)); nap(ADD(3, 1, 2));
            chay(20);
            kiem_tra("dung ngay, toan hang A: x3", x(3), 50);
            kiem_tra("so chu ky dung",             so_stall, 1);

            chuong_trinh_moi;
            nap(ADDI(2, 0, 8)); nap(LW(1, 0, 0)); nap(ADD(3, 2, 1));
            chay(20);
            kiem_tra("dung ngay, toan hang B: x3", x(3), 50);
            kiem_tra("so chu ky dung",             so_stall, 1);

            chuong_trinh_moi;
            nap(ADDI(2, 0, 8)); nap(LW(1, 0, 0)); nap(NOP); nap(ADD(3, 1, 2));
            chay(20);
            kiem_tra("cach 1 lenh: x3",            x(3), 50);
            kiem_tra("so chu ky dung",             so_stall, 0);
            ket_thuc_tc;
        end
    endtask

    // ================= HAZ_04: 6 lệnh rẽ nhánh =================
    // Nếu nhảy: x3, x4 không được ghi. Nếu không nhảy: cả x3, x4 bằng 1. x5 luôn bằng 1.
    task thu_nhanh(input string ten, input [2:0] f3, input [11:0] a, b, input nhay);
        begin
            chuong_trinh_moi;
            nap(ADDI(1, 0, a)); nap(ADDI(2, 0, b));
            nap(B_TYPE(f3, 1, 2, 12));
            nap(ADDI(3, 0, 1)); nap(ADDI(4, 0, 1));  // hai lệnh phải bị xóa khi nhảy
            nap(ADDI(5, 0, 1));                      // đích nhảy
            chay(20);
            kiem_tra(ten, {x(3) == 1, x(4) == 1, x(5) == 1}, nhay ? 3'b001 : 3'b111);
        end
    endtask
    task tc_branch_flush;
        begin
            bat_dau_tc("HAZ_04", "Re nhanh va xoa lenh nap sai");
            thu_nhanh("beq  5, 5   nhay",       BEQ,   5,  5, 1);
            thu_nhanh("beq  5, 6   khong nhay", BEQ,   5,  6, 0);
            thu_nhanh("bne  5, 6   nhay",       BNE,   5,  6, 1);
            thu_nhanh("bne  5, 5   khong nhay", BNE,   5,  5, 0);
            thu_nhanh("blt  -1, 1  nhay",       BLT,  -1,  1, 1);
            thu_nhanh("blt  1, -1  khong nhay", BLT,   1, -1, 0);
            thu_nhanh("bge  1, -1  nhay",       BGE,   1, -1, 1);
            thu_nhanh("bge  -1, 1  khong nhay", BGE,  -1,  1, 0);
            thu_nhanh("bltu 1, -1  nhay",       BLTU,  1, -1, 1);
            thu_nhanh("bltu -1, 1  khong nhay", BLTU, -1,  1, 0);
            thu_nhanh("bgeu -1, 1  nhay",       BGEU, -1,  1, 1);
            thu_nhanh("bgeu 1, -1  khong nhay", BGEU,  1, -1, 0);
            // Vòng lặp nhảy lùi: 10 + 9 + ... + 1 = 55
            chuong_trinh_moi;
            nap(ADDI(1, 0, 10));
            nap(ADD(2, 2, 1)); nap(ADDI(1, 1, -1)); nap(B_TYPE(BNE, 1, 0, -8));
            chay(70);
            kiem_tra("vong lap tinh tong 1..10", x(2), 55);
            ket_thuc_tc;
        end
    endtask

    // ================= APB_01: phân biệt RAM và UART theo địa chỉ =================
    task tc_mmio_decode;
        begin
            bat_dau_tc("APB_01", "Giai ma dia chi RAM va UART");
            chuong_trinh_moi;
            dut.T4.DM.RAM[0] = 0;
            dut.T4.DM.RAM[3] = 32'h5555_5555;        // cùng 8 bit địa chỉ thấp với BAUD_DIV
            nap(LUI(1, 20'h10000));                  // x1 = 0x1000_0000, địa chỉ gốc của UART
            nap(LUI(7, 20'h20000));                  // x7 = 0x2000_0000, không thuộc vùng nào
            nap(ADDI(2, 0, 100));
            nap(SW(2, 0, 0));                        // ghi RAM[0]
            nap(SW(2, 1, 12));                       // ghi BAUD_DIV
            nap(SW(2, 7, 12));                       // ghi ra ngoài vùng: phải bị bỏ qua
            nap(LW(3, 0, 0));                        // đọc RAM[0]
            nap(LW(4, 1, 12));                       // đọc BAUD_DIV
            nap(LW(5, 1, 16));                       // đọc CONTROL (mặc định 1)
            chay(40);
            kiem_tra("doc lai RAM[0]",            x(3), 100);
            kiem_tra("doc lai BAUD_DIV",          x(4), 100);
            kiem_tra("doc CONTROL",               x(5), 1);
            kiem_tra("RAM[3] khong bi ghi nham",  ram(3), 32'h5555_5555);
            kiem_tra("so lan ghi RAM",            so_ghi_ram, 1);
            kiem_tra("so giao dich APB",          so_psel, 3);
            ket_thuc_tc;
        end
    endtask

    initial begin
        tc_reset_fetch;
        tc_alu_ops;
        tc_load_store;
        tc_jump_upper;
        tc_fwd_mem;
        tc_fwd_wb_prio;
        tc_load_use_stall;
        tc_branch_flush;
        tc_mmio_decode;
        $display("\n===== TB_CPU: %0d/%0d testcase PASS =====", tong_pass, tong_testcase);
        $finish;
    end
endmodule
