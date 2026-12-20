module Tang4 (
    input         clk,
    input         rst,
    input  [31:0] resultM,
    input         RegWriteM,
    input  [1:0]  ResultSrcM,
    input  [31:0] RD2M,
    input  [31:0] PC4M,
    input  [4:0]  RdM,
    input         MemWriteM,
    input  [2:0]  funct3M,
    input         bus_ready,
    input  [31:0] bus_read_data,

    output        bus_req,
    output        bus_write,
    output [31:0] bus_address,
    output [31:0] bus_write_data,
    output        mem_ready,

    output [31:0] resultW,
    output        RegWriteW,
    output [1:0]  ResultSrcW,
    output [31:0] RDmemW,
    output [31:0] PC4W,
    output [4:0] RdW
);

    wire [31:0] local_RDmemM;
    wire [31:0] RDmemM;
    wire        is_uart_mmio;

    assign bus_address    = resultM;
    assign bus_write      = MemWriteM;
    assign bus_write_data = RD2M;
    assign is_uart_mmio   = (resultM[31:8] == 24'h100000);
    assign bus_req        = is_uart_mmio &&
                            (MemWriteM || (ResultSrcM == 2'b01));
    assign mem_ready      = !bus_req || bus_ready;
    assign RDmemM         = is_uart_mmio ? bus_read_data : local_RDmemM;

    Data_Memory DM (
        .clk    (clk),
        .WE     (MemWriteM && !is_uart_mmio),
        .funct3 (funct3M),
        .A      (resultM),
        .WD     (RD2M),
        .RD     (local_RDmemM)
    );

    Reg4 R4 (
        .clk        (clk),
        .rst        (rst),
        .StallW     (!mem_ready),
        .resultM    (resultM),
        .RegWriteM  (RegWriteM),
        .ResultSrcM (ResultSrcM),
        .RDmemM     (RDmemM),
        .PC4M       (PC4M),
        .RdM        (RdM),

        .resultW    (resultW),
        .RegWriteW  (RegWriteW),
        .ResultSrcW (ResultSrcW),
        .RDmemW     (RDmemW),
        .PC4W       (PC4W),
        .RdW        (RdW)
    );

endmodule

