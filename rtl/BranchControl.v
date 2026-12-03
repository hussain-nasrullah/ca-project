`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: BranchControl
// Description: Decides if the PC takes the branch/jal target.
//
//   beq, bne: ALU does SUB. Zero = 1 when rs1 == rs2.
//   blt, bge: ALU does SLT. Zero = 1 when rs1 >= rs2 (signed).
//
//   funct3 | instruction | taken when
//   000    | beq         | Zero
//   001    | bne         | !Zero
//   100    | blt         | !Zero  (SLT result = 1)
//   101    | bge         | Zero   (SLT result = 0)
//
// jal and jalr (Jump = 1) always change the PC. For jalr the
// next-PC mux after this one picks the ALU target instead.
//////////////////////////////////////////////////////////////////////////////////

module BranchControl(
    input  wire       Branch,
    input  wire       Jump,
    input  wire [2:0] funct3,
    input  wire       Zero,
    output wire       PCSrc
);
    reg taken;

    always @(*) begin
        case (funct3)
            3'b000:  taken = Zero;    // beq
            3'b001:  taken = ~Zero;   // bne
            3'b100:  taken = ~Zero;   // blt
            3'b101:  taken = Zero;    // bge
            default: taken = 1'b0;
        endcase
    end

    assign PCSrc = (Branch & taken) | Jump;

endmodule
