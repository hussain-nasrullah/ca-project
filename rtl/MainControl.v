`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04/16/2026 11:08:03 AM
// Design Name: 
// Module Name: MainControl
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module MainControl(
    input [6:0] opcode,
    output reg RegWrite,
    output reg ALUSrc,
    output reg MemRead,
    output reg MemWrite,
    output reg MemtoReg,
    output reg Branch,
    output reg Jump,      // jal, jalr: write PC+4 to rd, change PC
    output reg JumpReg,   // jalr: next PC = rs1 + imm (from ALU)
    output reg ALUSrcA,   // lui: ALU A input = 0
    output reg [1:0] ALUOp
);

always @(*) begin
    RegWrite = 0;
    ALUSrc   = 0;
    MemRead  = 0;
    MemWrite = 0;
    MemtoReg = 0;
    Branch   = 0;
    Jump     = 0;
    JumpReg  = 0;
    ALUSrcA  = 0;
    ALUOp    = 2'b00;

    case(opcode)
        7'b0110011: begin // R-type
            RegWrite = 1;
            ALUSrc   = 0;
            ALUOp    = 2'b10;
        end

        7'b0010011: begin // I-type ALU: addi, andi, ori, xori, slli, srli
            RegWrite = 1;
            ALUSrc   = 1;
            ALUOp    = 2'b10;
        end

        7'b0000011: begin // Load
            RegWrite = 1;
            ALUSrc   = 1;
            MemRead  = 1;
            MemtoReg = 1;
            ALUOp    = 2'b00;
        end

        7'b0100011: begin // Store
            ALUSrc   = 1;
            MemWrite = 1;
            ALUOp    = 2'b00;
        end

        7'b1100011: begin // Branch: beq, bne, blt, bge
            Branch = 1;
            ALUOp  = 2'b01;
        end

        7'b1101111: begin // JAL: rd = PC+4, PC = PC + imm
            RegWrite = 1;
            Jump     = 1;
        end

        7'b1100111: begin // JALR: rd = PC+4, PC = rs1 + imm
            RegWrite = 1;
            ALUSrc   = 1;
            ALUOp    = 2'b00;   // ADD
            Jump     = 1;
            JumpReg  = 1;
        end

        7'b0110111: begin // LUI: rd = 0 + imm
            RegWrite = 1;
            ALUSrcA  = 1;       // A = 0
            ALUSrc   = 1;       // B = U-type imm
            ALUOp    = 2'b00;   // ADD
        end
    endcase
end

endmodule
