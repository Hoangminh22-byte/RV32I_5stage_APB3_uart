// Physical-placement trial only. Read metadata is not latency aligned.
module Data_Memory(input clk, WE, input [2:0] funct3,
                   input [31:0] A, WD, output reg [31:0] RD);
    reg [3:0] mask;
    reg [31:0] din;
    wire [31:0] q;
    always @* begin
        mask = 4'b0;
        din = WD;
        case (funct3)
            3'b000: begin mask = 4'b0001 << A[1:0]; din = {4{WD[7:0]}}; end
            3'b001: begin mask = A[1] ? 4'b1100 : 4'b0011; din = {2{WD[15:0]}}; end
            3'b010: mask = 4'b1111;
            default: mask = 4'b0;
        endcase
    end
    sky130_sram_1kbyte_1rw1r_32x256_8 u_dmem (
        .clk0(clk), .csb0(1'b0), .web0(~WE), .wmask0(mask),
        .addr0({2'b00,A[7:2]}), .din0(din), .dout0(q),
        .clk1(clk), .csb1(1'b1), .addr1(8'b0), .dout1()
    );
    reg [7:0] b;
    reg [15:0] h;
    always @* begin
        case (A[1:0])
            2'b00: b = q[7:0];
            2'b01: b = q[15:8];
            2'b10: b = q[23:16];
            default: b = q[31:24];
        endcase
        h = A[1] ? q[31:16] : q[15:0];
        case (funct3)
            3'b000: RD = {{24{b[7]}},b};
            3'b001: RD = {{16{h[15]}},h};
            3'b010: RD = q;
            3'b100: RD = {24'b0,b};
            3'b101: RD = {16'b0,h};
            default: RD = 32'b0;
        endcase
    end
endmodule
