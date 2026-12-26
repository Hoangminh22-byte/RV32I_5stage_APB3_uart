module ALU (
    input [31:0] A,
    input [31:0] B,
    input [3:0] ALU_Control,
    output reg [31:0] result,
    output less,
    output less_unsigned,
    output zero
);
    wire [31:0] addorsub;
    wire [31:0] sum;
    // ADD / SUB
    assign addorsub = ALU_Control[0] ? ~B : B;
    assign sum = A + addorsub + ALU_Control[0];
    // Signed comparison
    assign less = ($signed(A) < $signed(B));
    // Unsigned comparison
    assign less_unsigned = (A < B)?1:0;
    always @(*) begin
        case (ALU_Control)
            4'b0000: result = sum;                  // ADD
            4'b0001: result = sum;                  // SUB
            4'b0010: result = A & B;                // AND
            4'b0011: result = A | B;                // OR
            4'b0100: result = A ^ B;                // XOR
            4'b0101: result = {31'b0, less};        // SLT
            4'b0110: result = A << B[4:0];          // SLL
            4'b0111: result = A >> B[4:0];          // SRL
            4'b1000: result = $signed(A) >>> B[4:0];// SRA
            4'b1001: result = {31'b0, less_unsigned}; // SLTU
            4'b1010: result = B;                    // LUI
            4'b1011: result = A + B;                 // AUIPC
            default: result = 32'b0;
        endcase
    end
    assign zero = (result == 32'b0);
endmodule