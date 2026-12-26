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
    wire        is_ram;
    wire [31:0] bus_shifted;
    reg  [31:0] bus_RDmemM;

    // Loads read the whole aligned register; the byte lane is selected below.
    // Stores keep the full address, so a misaligned store is still rejected.
    assign bus_address    = MemWriteM ? resultM : {resultM[31:2], 2'b00};
    assign bus_write      = MemWriteM;
    assign bus_write_data = RD2M;
    assign is_uart_mmio   = (resultM[31:8] == 24'h100000);
    assign is_ram         = (resultM[31:8] == 24'h000000);
    assign bus_req        = is_uart_mmio &&
                            (MemWriteM || (ResultSrcM == 2'b01));
    assign mem_ready      = !bus_req || bus_ready;

    // Unmapped addresses read as zero and ignore writes.
    assign RDmemM         = is_uart_mmio ? bus_RDmemM :
                            is_ram       ? local_RDmemM : 32'd0;

    // LB/LH/LW/LBU/LHU formatting for MMIO reads
    assign bus_shifted = bus_read_data >> {resultM[1:0], 3'b000};
    always @(*) begin
        case (funct3M)
            3'b000:  bus_RDmemM = {{24{bus_shifted[7]}}, bus_shifted[7:0]};
            3'b100:  bus_RDmemM = {24'b0, bus_shifted[7:0]};
            3'b001:  bus_RDmemM = resultM[1] ?
                         {{16{bus_read_data[31]}}, bus_read_data[31:16]} :
                         {{16{bus_read_data[15]}}, bus_read_data[15:0]};
            3'b101:  bus_RDmemM = resultM[1] ?
                         {16'b0, bus_read_data[31:16]} :
                         {16'b0, bus_read_data[15:0]};
            default: bus_RDmemM = bus_read_data;
        endcase
    end

    Data_Memory DM (
        .clk    (clk),
        .WE     (MemWriteM && is_ram),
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

