module extend (
    input [31:7] immin,
    input [2:0] immsrc,
    output reg [31:0] immext
);
    
    always @(immin or immsrc) begin
        case (immsrc)
            3'b000: immext = {{20{immin[31]}},immin[31:20]}; // (20 bit dấu + 12 bit imm) I-type
            3'b001: immext = {{20{immin[31]}},immin[31:25],immin[11:7]}; // (20 bit dấu + 7 bit imm cao + 5 bit imm thấp) S-type
            3'b010: immext = {{20{immin[31]}},immin[7],immin[30:25],immin[11:8],1'b0}; // B- type
            3'b011: immext = {{12{immin[31]}},immin[19:12],immin[20],immin[30:21],1'b0};
            3'b100: immext = {immin[31:12],12'b0};
            default: immext = 32'bx;
        endcase
    end

endmodule