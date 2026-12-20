module Reg4 (
    input clk,
    input rst,
    input StallW,
    input [31:0] resultM,
    input RegWriteM,
    input [1:0] ResultSrcM,
    input [31:0] RDmemM,
    input [31:0] PC4M,
    input [4:0] RdM,

    output reg [31:0] resultW,
    output reg RegWriteW,
    output reg [1:0] ResultSrcW,
    output reg [31:0] RDmemW,
    output reg [31:0] PC4W,
    output reg [4:0] RdW
);
    
	always @(posedge clk or posedge rst) begin
        if (rst) begin
            resultW		 <= 0;
			RegWriteW    <= 0;
			ResultSrcW   <= 0;
			RDmemW       <= 0;
			PC4W         <= 0;
            RdW          <= 0;
        end
		else if (!StallW) begin
			resultW		 <= resultM;
			RegWriteW    <= RegWriteM;
			ResultSrcW   <= ResultSrcM;
			RDmemW       <= RDmemM;
			PC4W         <= PC4M;
            RdW          <= RdM;
		end
    end
	
endmodule
