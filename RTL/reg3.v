module Reg3 (
    input clk, 
    input rst,
    input StallM,
    input [31:0] resultE,
    input [31:0] RD2E,
    input [31:0] PC4E,
    input [2:0] funct3E,
    input [1:0] ResultSrcE,
    input MemWriteE,
    input RegWriteE,
    input [4:0] Rs1E,
    input [4:0] Rs2E,
    input [4:0] RdE,

    output reg [31:0] resultM,
    output reg [31:0] RD2M,
    output reg [1:0] ResultSrcM,
    output reg [31:0] PC4M,
    output reg [2:0] funct3M,
    output reg MemWriteM,
    output reg RegWriteM,
    output reg [4:0] Rs1M,
    output reg [4:0] Rs2M,
    output reg [4:0] RdM
);
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            resultM		 <= 0 ;
			RD2M         <= 0 ;
			ResultSrcM   <= 0 ;
			PC4M         <= 0 ;
			funct3M      <= 0 ;
			MemWriteM    <= 0 ;
			RegWriteM    <= 0 ;
            Rs1M <= 0;
            Rs2M <= 0;
            RdM <= 0;
        end
        else if (!StallM) begin
            resultM		 <= resultE ;
			RD2M         <= RD2E ;
			ResultSrcM   <= ResultSrcE ;
			PC4M         <= PC4E ;
			funct3M      <= funct3E ;
			MemWriteM    <= MemWriteE ;
			RegWriteM    <= RegWriteE ;  
            Rs1M         <= Rs1E;
            Rs2M         <= Rs2E;
            RdM          <= RdE;  
        end
    end

endmodule
