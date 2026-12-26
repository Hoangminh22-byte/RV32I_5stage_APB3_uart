module regfile (
    input clk,
    input rst,
    input [4:0] A1,
    input [4:0] A2,
    input [4:0] A3,
    input WE3,
    input [31:0] WD3,
    output [31:0] RD1,
    output [31:0] RD2
);
    
    reg [31:0] regfile32 [31:0];
    integer i;
    //assign RD1 = regfile32[A1];
    //assign RD2 = regfile32[A2];

    assign RD1 = (WE3 && A3 != 0 && A1 == A3)
           ? WD3 : regfile32[A1];

    assign RD2 = (WE3 && A3 != 0 && A2 == A3)
           ? WD3 : regfile32[A2];

    always @(posedge clk or posedge rst) begin
    if (rst) begin
        for (i = 0; i < 32; i = i + 1) begin
            regfile32[i] <= 32'b0;
        end
    end
    else begin
        if (WE3 && A3 != 5'd0) begin
            regfile32[A3] <= WD3;
        end
    end
end

endmodule