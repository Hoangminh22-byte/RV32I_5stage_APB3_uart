module Reg1 (
    input clk,
    input rst,
    input [31:0] RDI,
    input [31:0] PC,
    input [31:0] PC4,
    input StallD,
    input FlushD,

    output reg [31:0] RDID,
    output reg [31:0] PCD,
    output reg [31:0] PC4D
);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            RDID <= 32'd0;
            PCD <= 32'd0;
            PC4D <= 32'd0;
        end
        else if (StallD) begin
            RDID <= RDID;
            PCD <= PCD;
            PC4D <= PC4D;
        end
        else if (FlushD) begin
            RDID <= 32'd0;
            PCD <= 32'd0;
            PC4D <= 32'd0;            
        end
        else begin
            RDID <= RDI;
            PCD <= PC;
            PC4D <= PC4;
        end
    end

endmodule