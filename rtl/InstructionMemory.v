`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04/16/2026 11:12:08 AM
// Design Name: 
// Module Name: InstructionMemory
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


module instructionMemory#(
    parameter OPERAND_LENGTH = 31,
    parameter MEM_FILE = "instructions.mem"   // program to load
    )(
    input [OPERAND_LENGTH:0] instAddress,
    output reg [31:0] instruction
);

// 1024 bytes = 256 instructions
reg [7:0] memory [0:1023];

    always @(*) begin
        instruction = { memory[instAddress + 3],
                        memory[instAddress + 2],
                        memory[instAddress + 1],
                        memory[instAddress] };
    end

    // Initialize memory (one byte per line, little endian)
    initial begin
        $readmemh(MEM_FILE, memory);
    end


endmodule
