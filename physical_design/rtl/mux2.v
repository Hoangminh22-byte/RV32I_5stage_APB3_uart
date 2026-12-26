module mux2 (
    input [31:0] A,
    input [31:0] B,
    input s,
    output [31:0] O
);

assign O = (~s) ? A:B;

endmodule