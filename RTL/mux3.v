module mux3 (
    input [31:0] A,
    input [31:0] B,
    input [31:0] C,
    input [1:0] s,
    output reg [31:0] O
);

    always @(A or B or C or s) begin
        case (s)
            2'b00: O = A;
            2'b01: O = B;
            2'b10: O = C;
            2'b11: O = 32'd0;
            default: O = 32'd0;
        endcase
    end
    
endmodule