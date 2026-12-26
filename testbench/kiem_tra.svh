// Phần dùng chung: so sánh kết quả và in PASS/FAIL cho từng testcase.
integer so_kiem_tra, so_loi;               // của testcase đang chạy
integer tong_pass = 0, tong_testcase = 0;
reg [8*8-1:0] ten_tc;                      // mã testcase, để dễ tìm trên dạng sóng

task bat_dau_tc(input [8*8-1:0] ma, input string ten);
    begin
        ten_tc = ma;
        so_kiem_tra = 0; so_loi = 0;
        $display("\n--- %0s: %s ---", ma, ten);
    end
endtask

// So sánh giá trị thực tế với giá trị mong đợi.
task kiem_tra(input string noi_dung, input [31:0] thuc_te, input [31:0] mong_doi);
    begin
        so_kiem_tra = so_kiem_tra + 1;
        if (thuc_te === mong_doi)
            $display("  [OK ] %s = %h", noi_dung, thuc_te);
        else begin
            so_loi = so_loi + 1;
            $display("  [SAI] %s = %h, mong doi %h", noi_dung, thuc_te, mong_doi);
        end
    end
endtask

task ket_thuc_tc;
    begin
        tong_testcase = tong_testcase + 1;
        if (so_loi == 0) tong_pass = tong_pass + 1;
        $display("KET QUA %0s: %s (%0d kiem tra, %0d loi)", ten_tc, so_loi == 0 ? "PASS" : "FAIL", so_kiem_tra, so_loi);
    end
endtask
