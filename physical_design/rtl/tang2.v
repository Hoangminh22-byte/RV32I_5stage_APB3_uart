module Tang2 (
    input         clk,
    input         rst,
    input  [31:0] InstrD,
    input  [31:0] PC4D,
    input  [31:0] PCD,
    input         FlushE,
    input         StallE,
    input  [31:0] WriteDataW,
    input  [4:0]  RdW,
    input         RegWriteW,

    output [4:0]  Rs1D,
    output [4:0]  Rs2D,
    output [31:0] RD1E,
    output [31:0] RD2E,
    output [31:0] PCE,
    output [31:0] PC4E,
    output [31:0] immextE,
    output [2:0]  funct3E,
    output [1:0]  ResultSrcE,
    output        MemWriteE,
    output [3:0]  ALU_ControlE,
    output        ALUSrc1E,
    output        ALUSrc2E,
    output        RegWriteE,
    output        branchE,
    output        jumpE,
    output [4:0]  Rs1E,
    output [4:0]  Rs2E,
    output [4:0]  RdE,
    output        is_jalrE
);

    wire [6:0]  opD;
    wire [2:0]  funct3D;
    wire [6:0]  funct7D;
    wire [4:0]  RdD;
    wire [2:0]  ImmSrcD;
    wire [31:0] RD1D;
    wire [31:0] RD2D;
    wire [31:0] immextD;
    wire [1:0]  ResultSrcD;
    wire        MemWriteD;
    wire [3:0]  ALU_ControlD;
    wire        ALUSrc1D;
    wire        ALUSrc2D;
    wire        RegWriteD;
    wire        branchD;
    wire        jumpD;
    wire        is_jalrD;

    assign opD     = InstrD[6:0];
    assign funct3D = InstrD[14:12];
    assign funct7D = InstrD[31:25];
    assign Rs1D    = InstrD[19:15];
    assign Rs2D    = InstrD[24:20];
    assign RdD     = InstrD[11:7];
    control_unit CU (
        .op          (opD),
        .funct3      (funct3D),
        .funct7      (funct7D),
        .ResultSrc   (ResultSrcD),
        .MemWrite    (MemWriteD),
        .Jump        (jumpD),
        .Branch      (branchD),
        .ALU_Control (ALU_ControlD),
        .is_jalr     (is_jalrD),
        .ALUSrc1     (ALUSrc1D),
        .ALUSrc2     (ALUSrc2D),
        .ImmSrc      (ImmSrcD),
        .RegWrite    (RegWriteD)
    );

    regfile R32 (
        .clk         (clk),
        .rst         (rst),
        .A1          (Rs1D),
        .A2          (Rs2D),
        .A3          (RdW),
        .WE3         (RegWriteW),
        .WD3         (WriteDataW),
        .RD1         (RD1D),
        .RD2         (RD2D)
    );

    extend EXt (
        .immin       (InstrD[31:7]),
        .immsrc      (ImmSrcD),
        .immext      (immextD)
    );

    Reg2 R2 (
        .clk          (clk),
        .rst          (rst),
        .Rs1D         (Rs1D),
        .Rs2D         (Rs2D),
        .RdD          (RdD),
        .RD1D         (RD1D),
        .RD2D         (RD2D),
        .PCD          (PCD),
        .PC4D         (PC4D),
        .immextD      (immextD),
        .funct3D      (funct3D),
        .ResultSrcD   (ResultSrcD),
        .MemWriteD    (MemWriteD),
        .ALU_ControlD (ALU_ControlD),
        .ALUSrc1D     (ALUSrc1D),
        .ALUSrc2D     (ALUSrc2D),
        .RegWriteD    (RegWriteD),
        .branchD      (branchD),
        .jumpD        (jumpD),
        .is_jalrD     (is_jalrD),
        .FlushE       (FlushE),
        .StallE       (StallE),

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

endmodule
