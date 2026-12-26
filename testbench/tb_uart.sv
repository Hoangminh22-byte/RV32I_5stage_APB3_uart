`timescale 1ns/1ps
// Testbench cho APB_Bridge và UART: 4 testcase.
// Testbench đóng vai CPU, đọc và ghi thanh ghi UART qua APB_Bridge bằng task ghi(...) và doc(...).
module tb_uart;
    `include "kiem_tra.svh"

    localparam [31:0] TX_DATA  = 32'h1000_0000, RX_DATA = 32'h1000_0004, STATUS = 32'h1000_0008,
                      BAUD_DIV = 32'h1000_000C, CONTROL = 32'h1000_0010;
    localparam DIV = 50;                             // số chu kỳ xung nhịp của 1 bit UART

    reg  clk = 0, rst = 1;
    reg  req = 0, write = 0;
    reg  [31:0] address = 0, write_data = 0;
    wire [31:0] read_data;
    wire ready, error;
    wire [31:0] PADDR, PWDATA, PRDATA;
    wire PSEL, PENABLE, PWRITE, PREADY, PSLVERR;
    wire uart_tx;
    reg  rx = 1, loopback = 0;                       // loopback = 1: nối TX về RX
    wire uart_rx = loopback ? uart_tx : rx;
    always #5 clk = ~clk;

    APB_Bridge bridge (.*);
    apb_uart #(.BASE_ADDR(32'h1000_0000)) uart (.PCLK(clk), .PRESETn(~rst), .*);

    // ---------- Đọc, ghi thanh ghi qua bus ----------
    reg     loi;                                     // PSLVERR của giao dịch vừa xong
    integer so_cho;                                  // số chu kỳ chờ (PREADY = 0)
    reg [31:0] du_lieu;                              // dữ liệu đọc về
    task giao_dich(input ghi_bus, input [31:0] dia_chi, input [31:0] gia_tri);
        begin
            so_cho = 0;
            @(negedge clk); req = 1; write = ghi_bus; address = dia_chi; write_data = gia_tri;
            @(negedge clk);                          // pha SETUP
            @(negedge clk);                          // pha ACCESS
            while (!ready) begin so_cho = so_cho + 1; @(negedge clk); end
            du_lieu = read_data; loi = PSLVERR;
            @(negedge clk); req = 0;
        end
    endtask
    task ghi(input [31:0] dia_chi, input [31:0] gia_tri); giao_dich(1, dia_chi, gia_tri); endtask
    task doc(input [31:0] dia_chi);                       giao_dich(0, dia_chi, 0);       endtask
    task doc_va_kiem_tra(input string noi_dung, input [31:0] dia_chi, input [31:0] mong_doi);
        begin doc(dia_chi); kiem_tra(noi_dung, du_lieu, mong_doi); end
    endtask

    task reset_uart;
        begin
            @(negedge clk); rst = 1; rx = 1; loopback = 0;
            repeat (3) @(negedge clk);
            rst = 0;
            ghi(BAUD_DIV, DIV);
        end
    endtask

    // ---------- Phía đường truyền nối tiếp ----------
    // Đọc một khung trên chân uart_tx, lấy mẫu ở giữa mỗi bit. khung[0] là bit start.
    reg [10:0] khung;
    task nhan_khung(input integer so_bit);
        integer i;
        begin
            khung = 0;
            wait (uart_tx == 0);                     // bắt đầu bit start
            repeat (DIV/2) @(negedge clk);
            for (i = 0; i < so_bit; i = i + 1) begin
                khung[i] = uart_tx;
                if (i < so_bit - 1) repeat (DIV) @(negedge clk);
            end
            repeat (DIV/2) @(negedge clk);           // hết bit stop
        end
    endtask
    // Gửi một khung vào chân uart_rx. bits[0] được gửi trước.
    task gui_khung(input [10:0] bits, input integer so_bit);
        integer i;
        begin
            for (i = 0; i < so_bit; i = i + 1) begin rx = bits[i]; repeat (DIV) @(negedge clk); end
            rx = 1;
            repeat (10) @(negedge clk);
        end
    endtask

    // ================= APB_02: giao thức APB =================
    task tc_apb_rw;
        begin
            bat_dau_tc("APB_02", "Giao thuc APB");
            reset_uart;
            // Quan sát từng pha của một giao dịch ghi BAUD_DIV = 100
            @(negedge clk); req = 1; write = 1; address = BAUD_DIV; write_data = 100;
            @(negedge clk) kiem_tra("pha SETUP : {PSEL,PENABLE}", {PSEL, PENABLE}, 2'b10);
            @(negedge clk) kiem_tra("pha ACCESS: {PSEL,PENABLE}", {PSEL, PENABLE}, 2'b11);
            @(negedge clk) kiem_tra("ket thuc  : {PSEL,PENABLE}", {PSEL, PENABLE}, 2'b00);
            req = 0;
            doc_va_kiem_tra("doc lai BAUD_DIV", BAUD_DIV, 100);
            // Giới hạn hợp lệ của BAUD_DIV là 50 đến 5208
            ghi(BAUD_DIV, 49);    kiem_tra("PSLVERR khi BAUD_DIV = 49",   loi, 1);
            ghi(BAUD_DIV, 5209);  kiem_tra("PSLVERR khi BAUD_DIV = 5209", loi, 1);
            doc_va_kiem_tra("BAUD_DIV giu gia tri cu", BAUD_DIV, 100);
            ghi(BAUD_DIV, 5208);  kiem_tra("PSLVERR khi BAUD_DIV = 5208", loi, 0);
            ghi(BAUD_DIV, 50);    kiem_tra("PSLVERR khi BAUD_DIV = 50",   loi, 0);
            doc(32'h1000_0014);   kiem_tra("PSLVERR khi sai dia chi",     loi, 1);
            // Ghi liền 3 byte: byte 1 đang phát, byte 2 nằm trong bộ đệm, byte 3 phải chờ
            fork
                begin
                    ghi(TX_DATA, 8'h11);  kiem_tra("byte 1: phai cho?", so_cho > 0, 0);
                    ghi(TX_DATA, 8'h22);  kiem_tra("byte 2: phai cho?", so_cho > 0, 0);
                    ghi(TX_DATA, 8'h33);  kiem_tra("byte 3: phai cho?", so_cho > 0, 1);
                    $display("        byte 3 cho %0d chu ky", so_cho);
                end
                begin
                    nhan_khung(10);  kiem_tra("byte 1 phat ra", khung[8:1], 8'h11);
                    nhan_khung(10);  kiem_tra("byte 2 phat ra", khung[8:1], 8'h22);
                    nhan_khung(10);  kiem_tra("byte 3 phat ra", khung[8:1], 8'h33);
                end
            join
            ket_thuc_tc;
        end
    endtask

    // ================= UART_01: phát =================
    task phat_byte(input [7:0] d, input integer so_bit);
        begin
            fork
                ghi(TX_DATA, d);
                nhan_khung(so_bit);
            join
        end
    endtask
    task tc_uart_tx;
        integer bat_dau;
        begin
            bat_dau_tc("UART_01", "Phat UART");
            reset_uart;
            // Khung = {stop, dữ liệu, start} hoặc {stop, parity, dữ liệu, start}
            ghi(CONTROL, 3'b001);  phat_byte(8'h57, 10);
            kiem_tra("0x57 khong parity", khung, {1'b1, 8'h57, 1'b0});
            ghi(CONTROL, 3'b011);  phat_byte(8'h57, 11);       // 0x57 có 5 bit 1
            kiem_tra("0x57 parity chan",  khung, {1'b1, 1'b1, 8'h57, 1'b0});
            ghi(CONTROL, 3'b111);  phat_byte(8'h57, 11);
            kiem_tra("0x57 parity le",    khung, {1'b1, 1'b0, 8'h57, 1'b0});
            // Đo độ dài bit start (0x55 có D0 = 1 nên mức thấp chỉ dài đúng 1 bit)
            ghi(CONTROL, 3'b001);
            repeat (DIV) @(negedge clk);
            doc_va_kiem_tra("TX_BUSY luc ranh", STATUS, 0);
            fork
                ghi(TX_DATA, 8'h55);
                begin
                    wait (uart_tx == 0);  bat_dau = $time;
                    wait (uart_tx == 1);
                    kiem_tra("so chu ky cua 1 bit", ($time - bat_dau) / 10, DIV);
                end
            join
            doc_va_kiem_tra("TX_BUSY khi dang phat", STATUS, 32'h08);
            repeat (12*DIV) @(negedge clk);
            doc_va_kiem_tra("TX_BUSY khi phat xong", STATUS, 0);
            ket_thuc_tc;
        end
    endtask

    // ================= UART_02: nhận =================
    task tc_uart_rx;
        begin
            bat_dau_tc("UART_02", "Nhan UART");
            reset_uart;
            gui_khung({1'b1, 8'hA5, 1'b0}, 10);
            doc_va_kiem_tra("RX_VALID = 1 khi nhan xong",  STATUS,  32'h10);
            doc_va_kiem_tra("byte nhan duoc",              RX_DATA, 32'hA5);
            doc_va_kiem_tra("doc xong thi RX_VALID = 0",   STATUS,  0);
            ghi(CONTROL, 3'b011);
            gui_khung({1'b1, 1'b1, 8'h57, 1'b0}, 11);
            doc_va_kiem_tra("nhan co parity chan",         RX_DATA, 32'h57);
            ghi(CONTROL, 3'b111);
            gui_khung({1'b1, 1'b0, 8'h57, 1'b0}, 11);
            doc_va_kiem_tra("nhan co parity le",           RX_DATA, 32'h57);
            // Overrun: byte thứ hai đến khi byte thứ nhất chưa được đọc
            ghi(CONTROL, 3'b001);
            gui_khung({1'b1, 8'h11, 1'b0}, 10);
            gui_khung({1'b1, 8'h22, 1'b0}, 10);
            doc_va_kiem_tra("RX_VALID va RX_OVERRUN",      STATUS,  32'h30);
            doc_va_kiem_tra("byte cu duoc giu",            RX_DATA, 32'h11);
            ket_thuc_tc;
        end
    endtask

    // ================= UART_03: loopback và các lỗi đường truyền =================
    task tc_uart_loopback;
        begin
            bat_dau_tc("UART_03", "Loopback va phat hien loi");
            reset_uart;
            loopback = 1;
            phat_byte(8'h3C, 10);
            repeat (10) @(negedge clk);
            doc_va_kiem_tra("loopback 0x3C", RX_DATA, 32'h3C);
            phat_byte(8'hC3, 10);
            repeat (10) @(negedge clk);
            doc_va_kiem_tra("loopback 0xC3", RX_DATA, 32'hC3);
            loopback = 0;
            // Start giả: xung thấp ngắn hơn nửa bit phải bị bỏ qua
            rx = 0; repeat (10) @(negedge clk); rx = 1;
            repeat (12*DIV) @(negedge clk);
            doc_va_kiem_tra("start gia bi bo qua", STATUS, 0);
            // Overrun, sai parity và sai bit stop: bật lần lượt 3 cờ lỗi
            ghi(CONTROL, 3'b011);
            gui_khung({1'b1, 1'b0, 8'h57, 1'b0}, 11);          // parity đúng phải là 1
            doc_va_kiem_tra("PARITY_ERROR",               STATUS, 32'h90);
            gui_khung({1'b1, 1'b1, 8'h57, 1'b0}, 11);          // byte trước chưa đọc
            doc_va_kiem_tra("them RX_OVERRUN",            STATUS, 32'hB0);
            gui_khung({1'b0, 1'b1, 8'h57, 1'b0}, 11);          // bit stop = 0
            repeat (DIV) @(negedge clk);
            doc_va_kiem_tra("them FRAMING_ERROR",         STATUS, 32'hF0);
            // Ghi 1 vào bit nào thì chỉ cờ đó bị xóa
            ghi(STATUS, 32'h20);  doc_va_kiem_tra("xoa RX_OVERRUN",    STATUS, 32'hD0);
            ghi(STATUS, 32'h40);  doc_va_kiem_tra("xoa FRAMING_ERROR", STATUS, 32'h90);
            ghi(STATUS, 32'h80);  doc_va_kiem_tra("xoa PARITY_ERROR",  STATUS, 32'h10);
            ket_thuc_tc;
        end
    endtask

    initial begin
        tc_apb_rw;
        tc_uart_tx;
        tc_uart_rx;
        tc_uart_loopback;
        $display("\n===== TB_UART: %0d/%0d testcase PASS =====", tong_pass, tong_testcase);
        $finish;
    end

    // Phòng khi mô phỏng bị treo
    initial begin #2_000_000; $display("LOI: mo phong qua thoi gian"); $finish; end
endmodule
