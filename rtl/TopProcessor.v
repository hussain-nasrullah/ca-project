`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04/16/2026 10:24:45 AM
// Design Name: 
// Module Name: topProcessor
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


module topProcessor #(
    parameter CLK_DIV = 100,           // 100 MHz board clock / 100 = 1 MHz CPU clock
    // Program in instruction memory:
    //   "instructions.mem"       Task 2: memory game (assembly/memory_game.s)
    //   "instructions_task1.mem" Task 1: Lab 10 FSM (assembly/fsm_countdown.s)
    parameter PROGRAM = "instructions.mem"
)(
    input  wire clk,                   // 100 MHz board clock (W5)
    input  wire rst,                   // BTNC: hardware reset
    input  wire btnU,                  // BTNU: memory-mapped button (lw at 0x300)
    input  wire [15:0] switches,
    output wire [15:0] LEDs
);
wire cpu_clk;                          // 1 MHz processor clock
wire [31:0] PCout, next, PC4;
wire [31:0] instruction;
wire Branch, MemRead, MemtoReg, MemWrite, ALUSrc, RegWrite;
wire Jump, JumpReg, ALUSrcA;
wire [1:0] ALUOp;
wire [3:0] ALUctrl;
wire PCSrc;
wire [31:0] imm;
wire [31:0] readData1, readData2, writeData;
wire [31:0] ALU_A, ALU_B, ALUResult;
wire zero;
wire [31:0] mem_readData;
wire [31:0] resultData;                // ALU result or memory data
wire [31:0] target;                    // branch / jal target
wire [31:0] branchNext;                // PC+4 or target
wire [31:0] jalrTarget = {ALUResult[31:1], 1'b0};

ClockDivider #(.DIVIDE(CLK_DIV)) clk_div_inst (
    .clk_in(clk),
    .clk_out(cpu_clk)
);

ALU alu_inst (
    .A(ALU_A),
    .B(ALU_B),
    .ALU_control(ALUctrl),
    .ALU_result(ALUResult),
    .Zero(zero)
);

Register reg_file_inst (
    .clk(cpu_clk),
    .rst(rst),
    .WriteEnable(RegWrite),
    .rs1(instruction[19:15]),
    .rs2(instruction[24:20]),
    .rd(instruction[11:7]),
    .WriteData(writeData),
    .ReadData1(readData1),
    .ReadData2(readData2)
);

AddressDecoder address_decoder_inst (
    .clk(cpu_clk),
    .rst(rst),
    .address(ALUResult),
    .readEnable(MemRead),
    .writeEnable(MemWrite),
    .writeData(readData2),
    .switches_in(switches),
    .button_in(btnU),
    .readData(mem_readData),
    .leds_out(LEDs)
);

MainControl main_ctrl_inst (
    .opcode(instruction[6:0]),
    .RegWrite(RegWrite),
    .ALUSrc(ALUSrc),
    .MemRead(MemRead),
    .MemWrite(MemWrite),
    .MemtoReg(MemtoReg),
    .Branch(Branch),
    .Jump(Jump),
    .JumpReg(JumpReg),
    .ALUSrcA(ALUSrcA),
    .ALUOp(ALUOp)
);

ALUControl alu_ctrl_inst (
    .ALUOp(ALUOp),
    .funct3(instruction[14:12]),
    .funct7(instruction[30]),
    .op5(instruction[5]),
    .ALUControl(ALUctrl)
);

BranchControl branch_ctrl_inst (
    .Branch(Branch),
    .Jump(Jump),
    .funct3(instruction[14:12]),
    .Zero(zero),
    .PCSrc(PCSrc)
);

instructionMemory #(.MEM_FILE(PROGRAM)) inst_mem (
    .instAddress(PCout),
    .instruction(instruction)
);

// ALU A: rs1, or 0 for lui
MUX alu_a_mux_inst (
    .in1(readData1),
    .in2(32'd0),
    .select(ALUSrcA),
    .out(ALU_A)
);

// ALU B: rs2 or immediate
MUX alu_mux_inst (
    .in1(readData2),
    .in2(imm),
    .select(ALUSrc),
    .out(ALU_B)
);

PC pc_inst (
    .clk(cpu_clk),
    .rst(rst),
    .next(next),
    .PCout(PCout)
);

PCAdder pc_adder_inst (
    .PCout(PCout),
    .PC4(PC4)
);

BranchAdd branch_add_inst (
    .PCout(PCout),
    .imm(imm),
    .target(target)
);

// Next PC: PC+4, or branch/jal target
MUX branch_mux_inst (
    .in1(PC4),
    .in2(target),
    .select(PCSrc),
    .out(branchNext)
);

// Next PC: jalr target (rs1 + imm) overrides
MUX jalr_mux_inst (
    .in1(branchNext),
    .in2(jalrTarget),
    .select(JumpReg),
    .out(next)
);

MUX memtoreg_mux_inst (
    .in1(ALUResult),
    .in2(mem_readData),
    .select(MemtoReg),
    .out(resultData)
);

// Write back: PC+4 for jal/jalr (return address)
MUX link_mux_inst (
    .in1(resultData),
    .in2(PC4),
    .select(Jump),
    .out(writeData)
);

immGen imm_gen_inst (
    .instruction(instruction),
    .imm(imm)
);

endmodule
