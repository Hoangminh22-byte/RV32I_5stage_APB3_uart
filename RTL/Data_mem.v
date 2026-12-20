module Data_Memory(
    input wire clk, WE,
    input wire [2:0] funct3,
    input wire [31:0] A, WD,
    output reg [31:0] RD
);

    reg [31:0] RAM [63:0];

    wire [31:0] RW;
    reg  [7:0] RB;
    reg  [15:0] RH;

    // Read word
    assign RW = RAM[A[7:2]];

    initial begin
        RAM[0] = 32'h00000005;
        RAM[1] = 32'h00000001;
        RAM[2] = 32'h00000004;
        RAM[3] = 32'h00000002;
        RAM[4] = 32'h00000008;
    end

    // Asynchronous Read
    always @(*) begin

        // Select Byte
        case (A[1:0])
            2'b00: RB = RW[7:0];
            2'b01: RB = RW[15:8];
            2'b10: RB = RW[23:16];
            2'b11: RB = RW[31:24];
            default: RB = 8'b0;
        endcase

        // Select Halfword
        if (A[1] == 1'b0)
            RH = RW[15:0];
        else
            RH = RW[31:16];

        // Load instructions
        case (funct3)
            3'b000: RD = {{24{RB[7]}}, RB};  // LB
            3'b001: RD = {{16{RH[15]}}, RH};  // LH
            3'b010: RD = RW;                 // LW
            3'b100: RD = {24'b0, RB};        // LBU
            3'b101: RD = {16'b0, RH};        // LHU
            default: RD = 32'b0;
        endcase
    end

    // Synchronous Write
    always @(posedge clk) begin
        if (WE) begin
            case (funct3)

                3'b000: begin // SB
                    case (A[1:0])
                        2'b00: RAM[A[7:2]][7:0]   <= WD[7:0];
                        2'b01: RAM[A[7:2]][15:8]  <= WD[7:0];
                        2'b10: RAM[A[7:2]][23:16] <= WD[7:0];
                        2'b11: RAM[A[7:2]][31:24] <= WD[7:0];
                    endcase
                end

                3'b001: begin // SH
                    if (A[1] == 1'b0)
                        RAM[A[7:2]][15:0] <= WD[15:0];
                    else
                        RAM[A[7:2]][31:16] <= WD[15:0];
                end

                3'b010: begin // SW
                    RAM[A[7:2]] <= WD;
                end

                default: begin
                end

            endcase
        end
    end

endmodule
