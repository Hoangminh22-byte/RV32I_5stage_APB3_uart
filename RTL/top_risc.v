module top_riscv (
    input         clk,
    input         rst,
    input         uart_rx,
    output        uart_tx
);

    // Dây nối tầng Fetch (1) & Decode (2)
    //wire [31:0] PC_next;
    wire [31:0] PC4D, PCD, InstrD;
    wire [4:0]  Rs1D, Rs2D;

    // Dây nối tầng Execute (3)
    wire [31:0] RD1E, RD2E, PCE, PC4E, immextE;
    wire [2:0]  funct3E;
    wire [1:0]  ResultSrcE;
    wire        MemWriteE, ALUSrc1E, ALUSrc2E, RegWriteE, branchE, jumpE, is_jalrE;
    wire [4:0]  Rs1E, Rs2E, RdE;
    wire [3:0]  ALU_ControlE;
    wire [31:0] PC_immE;
    wire [1:0]  PCSrcE;

    // Dây nối tầng Memory (4)
    wire [31:0] resultE, resultM, ALUresultM, RD2M, PC4M;
    wire [1:0]  ResultSrcM;
    wire [2:0]  funct3M;
    wire        MemWriteM, RegWriteM;
    wire [4:0]  Rs1M, Rs2M, RdM;

    // Dây nối tầng Writeback (W)
    wire [31:0] resultW, RDmemW, PC4W;
    wire [1:0]  ResultSrcW;
    wire        RegWriteW;
    wire [4:0]  RdW;
    wire [31:0] WriteDataW;

    // Tín hiệu Hazard & Forwarding
    wire [1:0]  ForwardAE, ForwardBE;
    wire        ResultSrcE0;
    wire        lwStall, StallF, StallD, FlushD, FlushE;

    wire        mem_ready;
    wire        StallM;
    wire        apb_req, apb_write, apb_ready, apb_error;
    wire [31:0] apb_address, apb_wdata, apb_rdata;
    wire [31:0] PADDR, PWDATA;
    wire        PSEL, PENABLE, PWRITE, PREADY, PSLVERR;
    wire [31:0] PRDATA;

    assign StallM = !mem_ready;

    assign ALUresultM  = resultM;
    assign ResultSrcE0 = ResultSrcE[0];


    mux3 MT5 (
        .A (resultW),
        .B (RDmemW),
        .C (PC4W),
        .s (ResultSrcW),
        .O (WriteDataW)
    );

    Tang1 T1 (
        .clk      (clk),
        .rst      (rst),
        .resultE   (resultE),
        .PC_immE  (PC_immE),
        .PCSrcE   (PCSrcE),
        .StallF   (StallF),
        .FlushD   (FlushD),
        .StallD   (StallD),

        .PC4D     (PC4D),
        .RDID     (InstrD),
        .PCD      (PCD)
    );

    Tang2 T2 (
        .clk          (clk),
        .rst          (rst),
        .InstrD       (InstrD),
        .PC4D         (PC4D),
        .PCD          (PCD),
        .FlushE       (FlushE),
        .StallE       (StallM),
        .WriteDataW   (WriteDataW),
        .RdW          (RdW),
        .RegWriteW    (RegWriteW),

        .Rs1D         (Rs1D),
        .Rs2D         (Rs2D),
        .RD1E         (RD1E),
        .RD2E         (RD2E),
        .PCE          (PCE),
        .PC4E         (PC4E),
        .immextE      (immextE),
        .funct3E      (funct3E),
        .ResultSrcE   (ResultSrcE),
        .MemWriteE    (MemWriteE),
        .ALU_ControlE (ALU_ControlE),
        .ALUSrc1E     (ALUSrc1E),
        .ALUSrc2E     (ALUSrc2E),
        .RegWriteE    (RegWriteE),
        .branchE      (branchE),
        .jumpE        (jumpE),
        .Rs1E         (Rs1E),
        .Rs2E         (Rs2E),
        .RdE          (RdE),
        .is_jalrE     (is_jalrE)
    );

    Tang3 T3 (
        .clk          (clk),
        .rst          (rst),
        .RD1E         (RD1E),
        .RD2E         (RD2E),
        .PCE          (PCE),
        .PC4E         (PC4E),
        .immextE      (immextE),
        .funct3E      (funct3E),
        .ResultSrcE   (ResultSrcE),
        .MemWriteE    (MemWriteE),
        .ALU_ControlE (ALU_ControlE),
        .ALUSrc1E     (ALUSrc1E),
        .ALUSrc2E     (ALUSrc2E),
        .RegWriteE    (RegWriteE),
        .branchE      (branchE),
        .jumpE        (jumpE),
        .Rs1E         (Rs1E),
        .Rs2E         (Rs2E),
        .RdE          (RdE),
        .is_jalrE     (is_jalrE),
        .ForwardAE    (ForwardAE),
        .ForwardBE    (ForwardBE),
        .ALUresultM   (ALUresultM),
        .resultW      (WriteDataW),
        .StallM       (StallM),

        .resultE      (resultE),
        .resultM      (resultM),
        .RD2M         (RD2M),
        .ResultSrcM   (ResultSrcM),
        .PC4M         (PC4M),
        .funct3M      (funct3M),
        .MemWriteM    (MemWriteM),
        .RegWriteM    (RegWriteM),
        .Rs1M         (Rs1M),
        .Rs2M         (Rs2M),
        .RdM          (RdM),
        .PC_immE      (PC_immE),
        .PCSrcE       (PCSrcE)
    );

    Tang4 T4 (
        .clk        (clk),
        .rst        (rst),
        .resultM    (resultM),
        .RegWriteM  (RegWriteM),
        .ResultSrcM (ResultSrcM),
        .RD2M       (RD2M),
        .PC4M       (PC4M),
        .RdM        (RdM),
        .MemWriteM  (MemWriteM),
        .funct3M    (funct3M),
        .bus_ready  (apb_ready),
        .bus_read_data(apb_rdata),
        .bus_req    (apb_req),
        .bus_write  (apb_write),
        .bus_address(apb_address),
        .bus_write_data(apb_wdata),
        .mem_ready  (mem_ready),

        .resultW    (resultW),
        .RegWriteW  (RegWriteW),
        .ResultSrcW (ResultSrcW),
        .RDmemW     (RDmemW),
        .PC4W       (PC4W),
        .RdW        (RdW)
    );

    Hazard_unit HA (
        .Rs1E        (Rs1E),
        .Rs1D        (Rs1D),
        .Rs2E        (Rs2E),
        .Rs2D        (Rs2D),
        .RdM         (RdM),
        .RdW         (RdW),
        .RdE         (RdE),
        .PCSrcE      (PCSrcE),
        .ResultSrcE0 (ResultSrcE0),
        .RegWriteM   (RegWriteM),
        .RegWriteW   (RegWriteW),
        .MemWriteM   (MemWriteM),
        .ResultSrcM  (ResultSrcM),
        .mem_ready   (mem_ready),

        .ForwardAE   (ForwardAE),
        .ForwardBE   (ForwardBE),
        .lwStall     (lwStall),
        .StallF      (StallF),
        .StallID     (StallD),
        .FlushD      (FlushD),
        .FlushE      (FlushE)
    );

    APB_Bridge UART_BRIDGE (
        .clk        (clk),
        .rst        (rst),
        .req        (apb_req),
        .write      (apb_write),
        .address    (apb_address),
        .write_data (apb_wdata),
        .ready      (apb_ready),
        .read_data  (apb_rdata),
        .error      (apb_error),
        .PADDR      (PADDR),
        .PSEL       (PSEL),
        .PENABLE    (PENABLE),
        .PWRITE     (PWRITE),
        .PWDATA     (PWDATA),
        .PREADY     (PREADY),
        .PRDATA     (PRDATA),
        .PSLVERR    (PSLVERR)
    );

    apb_uart #(
        .BASE_ADDR (32'h1000_0000)
    ) UART (
        .PCLK    (clk),
        .PRESETn (~rst),
        .PADDR   (PADDR),
        .PSEL    (PSEL),
        .PENABLE (PENABLE),
        .PWRITE  (PWRITE),
        .PWDATA  (PWDATA),
        .PREADY  (PREADY),
        .PRDATA  (PRDATA),
        .PSLVERR (PSLVERR),
        .uart_tx (uart_tx),
        .uart_rx (uart_rx)
    );

endmodule
