// Physical-placement trial only. No boot loader or fetch latency control.
module Instruction_Memory(input clk, input [31:0] A, output [31:0] RD);
    sky130_sram_1kbyte_1rw1r_32x256_8 u_imem (
        .clk0(clk), .csb0(1'b1), .web0(1'b1), .wmask0(4'b0),
        .addr0(8'b0), .din0(32'b0), .dout0(),
        .clk1(clk), .csb1(1'b0), .addr1({2'b00,A[7:2]}), .dout1(RD)
    );
endmodule
