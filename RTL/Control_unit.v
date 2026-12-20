module control_unit (
    input [6:0] op,
    input [2:0] funct3,
    input [6:0] funct7,

    output [1:0] ResultSrc,
    output MemWrite,
    output Jump,
    output Branch,
    output [3:0] ALU_Control,
    output is_jalr,
    output ALUSrc1,
    output ALUSrc2,

    output [2:0] ImmSrc,
    output RegWrite
);
    wire [1:0] ALUOp;
    wire funct7b5;
    // Identify JALR
    assign is_jalr = ~op[3];
    assign funct7b5 = funct7[5];
    // Main decoder
    Main_dec main_decoder (
        .op(op),
        .ImmSrc(ImmSrc),
        .ALUSrc1(ALUSrc1),
        .ALUSrc2(ALUSrc2),
        .MemWrite(MemWrite),
        .ResultSrc(ResultSrc),
        .Branch(Branch),
        .ALUOp(ALUOp),
        .Jump(Jump),
        .RegWrite(RegWrite)
    );
    // ALU decoder
    aludec alu_decoder (
        .op(op),
        .funct3(funct3),
        .funct7b5(funct7b5),
        .ALUOp(ALUOp),

        .ALU_Control(ALU_Control)
    );

endmodule

module branch (
    input Branch,
    input [2:0] funct3,
    input jump,
    input is_jalr, // is jal
    input zero,
    input less,
    input less_unsigned,
    output reg [1:0] PCSrc
);
    reg outbranch;
    always @(*) begin
        outbranch = 1'b0;
        if (Branch) begin
            case (funct3)
                3'b000: outbranch = zero;           // BEQ
                3'b001: outbranch = !zero;          // BNE
                3'b100: outbranch = less;           // BLT
                3'b101: outbranch = !less;          // BGE
                3'b110: outbranch = less_unsigned;  // BLTU
                3'b111: outbranch = !less_unsigned;// BGEU
                default: outbranch = 1'b0;
            endcase
        end
        if (jump && is_jalr) PCSrc = 2'b10; // JALR
        else if (jump || outbranch) PCSrc = 2'b01; // JAL or Branch
        else PCSrc = 2'b00; // PC + 4
    end
endmodule

module Main_dec (
    input [6:0] op,

    output reg [2:0] ImmSrc,
    output reg ALUSrc1,
    output reg ALUSrc2,
    output reg MemWrite,
    output reg [1:0] ResultSrc,
    output reg Branch,
    output reg [1:0] ALUOp,
    output reg Jump,
    output reg RegWrite
);

    reg [12:0] control_out;

    always @(*) begin
        case (op)
            7'b0110011: control_out = 13'b1_000_0_0_0_00_0_10_0; // R-type
            7'b0010011: control_out = 13'b1_000_0_1_0_00_0_10_0; // I-type ALU
            7'b0000011: control_out = 13'b1_000_0_1_0_01_0_00_0; // LW
            7'b0100011: control_out = 13'b0_001_0_1_1_00_0_00_0; // SW
            7'b1100011: control_out = 13'b0_010_0_0_0_00_1_01_0; // Branch
            7'b1101111: control_out = 13'b1_011_0_0_0_10_0_00_1; // JAL
            7'b0110111: control_out = 13'b1_100_0_1_0_00_0_11_0; // LUI
            7'b0010111: control_out = 13'b1_100_1_1_0_00_0_11_0; // AUIPC
            7'b1100111: control_out = 13'b1_000_0_1_0_10_0_00_1; // JALR
            default: control_out = 13'b0_000_0_0_0_00_0_00_0;
        endcase
        {
            RegWrite,
            ImmSrc,
            ALUSrc1,
            ALUSrc2,
            MemWrite,
            ResultSrc,
            Branch,
            ALUOp,
            Jump
        } = control_out;
    end
endmodule


module aludec (
    input [6:0] op,
    input [2:0] funct3,
    input funct7b5,
    input [1:0] ALUOp,
    output reg [3:0] ALU_Control
);
    always @(*) begin
        ALU_Control = 4'b0000;
        case (ALUOp)
            // ADD: LW, SW, JALR
            2'b00: ALU_Control = 4'b0000;
            // SUB: Branch comparison
            2'b01: ALU_Control = 4'b0001;
            // R-type and I-type ALU
            2'b10: begin
                case (funct3)
                    3'b000: begin
                        if (funct7b5 && op[5])
                            ALU_Control = 4'b0001; // SUB
                        else
                            ALU_Control = 4'b0000; // ADD
                    end
                    3'b001: ALU_Control = 4'b0110; // SLL
                    3'b010: ALU_Control = 4'b0101; // SLT
                    3'b011: ALU_Control = 4'b1001; // SLTU
                    3'b100: ALU_Control = 4'b0100; // XOR
                    3'b101: begin
                        if (funct7b5) ALU_Control = 4'b1000; // SRA
                        else ALU_Control = 4'b0111; // SRL
                    end
                    3'b110: ALU_Control = 4'b0011; // OR
                    3'b111: ALU_Control = 4'b0010; // AND
                    default: ALU_Control = 4'b0000;
                endcase
            end
            // LUI / AUIPC
            2'b11: begin
                if (op[5]) ALU_Control = 4'b1010; // LUI: PASS B
                else ALU_Control = 4'b1011; // AUIPC: ADD
            end
            default:
                ALU_Control = 4'b0000;
        endcase
    end
endmodule