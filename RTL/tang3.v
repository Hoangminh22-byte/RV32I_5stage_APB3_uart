module Tang3 (
    input         clk,
    input         rst,
    input  [31:0] RD1E,
    input  [31:0] RD2E,
    input  [31:0] PCE,
    input  [31:0] PC4E,
    input  [31:0] immextE,
    input  [2:0]  funct3E,
    input  [1:0]  ResultSrcE,
    input         MemWriteE,
    input  [3:0]  ALU_ControlE,
    input         ALUSrc1E,
    input         ALUSrc2E,
    input         RegWriteE,
    input         branchE,
    input         jumpE,
    input  [4:0]  Rs1E,
    input  [4:0]  Rs2E,
    input  [4:0]  RdE,
    input         is_jalrE,
    input  [1:0]  ForwardAE,
    input  [1:0]  ForwardBE,
    input  [31:0] ALUresultM,
    input  [31:0] resultW,
    input         StallM,

    output [31:0] resultE,
    output [31:0] resultM,
    output [31:0] RD2M,
    output [1:0]  ResultSrcM,
    output [31:0] PC4M,
    output [2:0]  funct3M,
    output        MemWriteM,
    output        RegWriteM,
    output [4:0]  Rs1M,
    output [4:0]  Rs2M,
    output [4:0]  RdM,
    output [31:0] PC_immE,
    output [1:0]  PCSrcE
);

    wire [31:0] SrcA, SrcB, A, B;
    wire [31:0] ALUresultE;
    wire        less, less_unsigned, zero;


    mux2 M21 (
        .A (SrcA),
        .B (PCE),
        .s (ALUSrc1E),
        .O (A)
    );

    mux2 M22 (
        .A (SrcB),
        .B (immextE),
        .s (ALUSrc2E),
        .O (B)
    );

    mux3 FAE (
        .A (RD1E),
        .B (resultW),
        .C (ALUresultM),
        .s (ForwardAE),
        .O (SrcA)
    );

    mux3 FBE (
        .A (RD2E),
        .B (resultW),
        .C (ALUresultM),
        .s (ForwardBE),
        .O (SrcB)
    );

    adder PCim (
        .A (PCE),
        .B (immextE),
        .C (PC_immE)
    );

    ALU ALu (
        .A           (A),
        .B           (B),
        .ALU_Control (ALU_ControlE),
        .result      (resultE),
        .less        (less),
        .less_unsigned (less_unsigned),
        .zero        (zero)
    );

    branch Brn (
        .Branch        (branchE),
        .funct3        (funct3E),
        .jump          (jumpE),
        .is_jalr       (is_jalrE),
        .zero          (zero),
        .less          (less),
        .less_unsigned (less_unsigned),
        .PCSrc         (PCSrcE)
    );

    Reg3 R3 (
        .clk        (clk),
        .rst        (rst),
        .StallM     (StallM),
        .resultE    (resultE),
        .RD2E       (SrcB),
        .PC4E       (PC4E),
        .funct3E    (funct3E),
        .ResultSrcE (ResultSrcE),
        .MemWriteE  (MemWriteE),
        .RegWriteE  (RegWriteE),
        .Rs1E       (Rs1E),
        .Rs2E       (Rs2E),
        .RdE        (RdE),

        .resultM    (resultM),
        .RD2M       (RD2M),
        .ResultSrcM (ResultSrcM),
        .PC4M       (PC4M),
        .funct3M    (funct3M),
        .MemWriteM  (MemWriteM),
        .RegWriteM  (RegWriteM),
        .Rs1M       (Rs1M),
        .Rs2M       (Rs2M),
        .RdM        (RdM)
    );

endmodule
