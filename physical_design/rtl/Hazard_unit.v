module Hazard_unit (
    input [4:0] Rs1E,
    input [4:0] Rs1D,
    input [4:0] Rs2E,
    input [4:0] Rs2D,
    input [4:0] RdM,
    input [4:0] RdW,
    input [4:0] RdE,
    input [1:0] PCSrcE,
    input ResultSrcE0,
    input RegWriteM,
    input RegWriteW,
    input MemWriteM,
    input [1:0] ResultSrcM,
    input mem_ready,

    output reg [1:0] ForwardAE,
    output reg [1:0] ForwardBE,
    output lwStall,
    output StallF,
    output StallID,
    output FlushD,
    output FlushE
);
    wire branorjump;
    assign branorjump = (PCSrcE == 2'b00)? 1'b0 : 1'b1;
    assign lwStall = ((Rs1D==RdE)||(Rs2D==RdE))&&ResultSrcE0&&(RdE!=0) ;

    assign FlushD = branorjump;
    assign FlushE = lwStall || branorjump;

    wire mem_validM = MemWriteM || (ResultSrcM == 2'b01);
    wire stall_mem  = mem_validM && !mem_ready;

    assign StallF = lwStall || stall_mem;
    assign StallID = lwStall || stall_mem;

    always @(*) begin
        if((Rs1E == RdM) && RegWriteM && (Rs1E != 0)) ForwardAE = 2'b10;
        else if ((Rs1E == RdW) && RegWriteW && (Rs1E != 0)) begin
            ForwardAE = 2'b01;
        end else begin
            ForwardAE = 2'b00;
        end
        if((Rs2E == RdM) && RegWriteM && (Rs2E != 0)) ForwardBE = 2'b10;
        else if ((Rs2E == RdW) && RegWriteW && (Rs2E != 0)) begin
            ForwardBE = 2'b01;
        end else begin
            ForwardBE = 2'b00;
        end
    end

endmodule