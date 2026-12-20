module Tang1 (
    input clk,
    input rst,
    input [31:0] resultE,
    input [31:0] PC_immE,
    input [1:0] PCSrcE,
    input StallF,
    input FlushD,
    input StallD,

    output [31:0] PC4D,
    output [31:0] RDID,
    output [31:0] PCD
);
    
    wire [31:0] PC_next, PC, PC4, RDI, PC_jalr;

    // JALR clears bit 0 of the computed target per the RISC-V spec.
    assign PC_jalr = {resultE[31:1], 1'b0};
    mux3 M3tang1 ( .A(PC4), .B(PC_immE), .C(PC_jalr), .s(PCSrcE), .O(PC_next));
    pc_Count pccount (.clk(clk), .rst(rst), .StallF(StallF),.PC_next(PC_next), .PC(PC));
    pc_4 PCadd4 (.pc(PC), .pc4(PC4));
    Instruction_Memory IM (.A(PC), .RD(RDI));
    Reg1 R1 (.clk(clk), .rst(rst), .RDI(RDI), .PC(PC), .PC4(PC4), .StallD(StallD),
    .FlushD(FlushD) , .RDID(RDID), .PCD(PCD), .PC4D(PC4D));

endmodule
