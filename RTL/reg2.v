module Reg2 (
    input clk,
    input rst,
    input [4:0] Rs1D,
	input [4:0] Rs2D,
	input [4:0] RdD ,
    input [31:0] RD1D,
    input [31:0] RD2D,
    input [31:0] PCD,
    input [31:0] PC4D,
    input [31:0] immextD,
    input [2:0] funct3D,
    input [1:0] ResultSrcD,
    input MemWriteD,
    input [3:0] ALU_ControlD,
    input ALUSrc1D,
    input ALUSrc2D,
    input RegWriteD,
    input branchD,
    input jumpD,
    input is_jalrD,
    input FlushE,
    input StallE,

    output reg [31:0] RD1E,
    output reg [31:0] RD2E,
    output reg [31:0] PCE,
    output reg [31:0] PC4E,
    output reg [31:0] immextE,
    output reg [2:0] funct3E,
    output reg [1:0] ResultSrcE,
    output reg MemWriteE,
    output reg [3:0] ALU_ControlE,
    output reg ALUSrc1E,
    output reg ALUSrc2E,
    output reg RegWriteE,
    output reg branchE,
    output reg jumpE,
    output reg [4:0] Rs1E,
    output reg [4:0] Rs2E,
    output reg [4:0] RdE,
    output reg is_jalrE
);
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            RD1E <= 0;
            RD2E <= 0;
            PCE <= 0;
            PC4E <= 0;
            immextE <= 0;
            funct3E <= 0;
            ResultSrcE <= 0;
            MemWriteE <= 0;
            ALU_ControlE <= 0;
            ALUSrc1E <= 0;
            ALUSrc2E <= 0;
            RegWriteE <= 0;
            branchE <= 0;
            jumpE <= 0;
            Rs1E <= 0;
            Rs2E <= 0;
            RdE <= 0;
            is_jalrE <= 0;
        end
        else if (StallE) begin
            // Hold ID/EX, even if FlushE is asserted during the stall.
        end
        else if (FlushE) begin
            RD1E <= 0;
            RD2E <= 0;
            PCE <= 0;
            PC4E <= 0;
            immextE <= 0;
            funct3E <= 0;
            ResultSrcE <= 0;
            MemWriteE <= 0;
            ALU_ControlE <= 0;
            ALUSrc1E <= 0;
            ALUSrc2E <= 0;
            RegWriteE <= 0;
            branchE <= 0;
            jumpE <= 0;
            Rs1E <= 0;
            Rs2E <= 0;
            RdE <= 0;
            is_jalrE <= 0;
        end
        else begin
            RD1E <= RD1D;
            RD2E <= RD2D;
            PCE <= PCD;
            PC4E <= PC4D;
            immextE <= immextD;
            funct3E <= funct3D;
            ResultSrcE <= ResultSrcD;
            MemWriteE <= MemWriteD;
            ALU_ControlE <= ALU_ControlD;
            ALUSrc1E <= ALUSrc1D;
            ALUSrc2E <= ALUSrc2D;
            RegWriteE <= RegWriteD;
            branchE <= branchD;
            jumpE <= jumpD;
            Rs1E <=  Rs1D;
            Rs2E <=  Rs2D;
            RdE  <=  RdD ;
            is_jalrE <= is_jalrD;
        end
    end

endmodule
