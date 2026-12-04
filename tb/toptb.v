`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: tb_TopLevelProcessor
// Description: Plays two rounds of memory_game.s on topProcessor.
//   Start:   game starts right after reset (all switches down).
//   Round 1: flip the correct switches -> all LEDs blink.
//   Round 2: flip a wrong switch -> game over display (0xF000 | level),
//            held while the wrong switch stays up.
//   Every lui, blt and bge the CPU runs is checked against the
//   RISC-V definition.
//
//   CLK_DIV = 2 here, so the CPU runs at 50 MHz and the test ends sooner.
//   Program delays count instructions, so the game behaves the same.
//   Needs about 200 ms of simulated time: use "run -all".
//////////////////////////////////////////////////////////////////////////////////

module tb_TopLevelProcessor();

    reg clk = 0;
    reg rst = 1;
    reg [15:0] switches = 16'd0;
    wire [15:0] LEDs;

    topProcessor #(.CLK_DIV(2)) uut (
        .clk(clk),
        .rst(rst),
        .switches(switches),
        .btnU(1'b0),
        .LEDs(LEDs)
    );

    always #5 clk = ~clk;

    // Program registers (see memory_game.s)
    wire [31:0] level   = uut.reg_file_inst.registers[18];   // x18
    wire [31:0] pattern = uut.reg_file_inst.registers[19];   // x19

    integer errors = 0;
    integer n_lui = 0, n_blt = 0, n_bge = 0;

    // ------------------------------------------------------------
    // Check the three new instructions on every CPU clock
    // ------------------------------------------------------------
    wire [31:0] instr  = uut.instruction;
    wire [6:0]  opcode = instr[6:0];
    wire [2:0]  funct3 = instr[14:12];
    wire signed [31:0] rs1 = uut.readData1;
    wire signed [31:0] rs2 = uut.readData2;
    wire [31:0] b_target = uut.PCout + {{19{instr[31]}}, instr[31], instr[7],
                                        instr[30:25], instr[11:8], 1'b0};
    wire [31:0] lui_value = {instr[31:12], 12'b0};

    always @(posedge uut.cpu_clk) if (!rst) begin
        if (opcode == 7'b0110111) begin                         // lui
            n_lui = n_lui + 1;
            if (!uut.RegWrite || uut.writeData !== lui_value) begin
                errors = errors + 1;
                $display("FAIL lui at PC=%h: wrote %h, expected %h", uut.PCout, uut.writeData, lui_value);
            end else if (n_lui == 1)
                $display("[%0t] lui  x%0d, 0x%h -> x%0d = %h  OK",
                         $time, instr[11:7], instr[31:12], instr[11:7], uut.writeData);
        end

        if (opcode == 7'b1100011 && funct3 == 3'b100) begin    // blt
            n_blt = n_blt + 1;
            if (uut.next !== ((rs1 < rs2) ? b_target : uut.PCout + 4)) begin
                errors = errors + 1;
                $display("FAIL blt at PC=%h: %0d < %0d, next=%h", uut.PCout, rs1, rs2, uut.next);
            end else if (n_blt == 1)
                $display("[%0t] blt  %0d < %0d -> %s  OK",
                         $time, rs1, rs2, (rs1 < rs2) ? "taken" : "not taken");
        end

        if (opcode == 7'b1100011 && funct3 == 3'b101) begin    // bge
            n_bge = n_bge + 1;
            if (uut.next !== ((rs1 >= rs2) ? b_target : uut.PCout + 4)) begin
                errors = errors + 1;
                $display("FAIL bge at PC=%h: %0d >= %0d, next=%h", uut.PCout, rs1, rs2, uut.next);
            end else if (n_bge == 1)
                $display("[%0t] bge  %0d >= %0d -> %s  OK",
                         $time, rs1, rs2, (rs1 >= rs2) ? "taken" : "not taken");
        end
    end

    // ------------------------------------------------------------
    // Player
    // ------------------------------------------------------------
    // Wait for the pattern, then flip switches.
    task play_round(input correct);
        reg [15:0] shown;
        reg [15:0] wrong;
        integer i;
        begin
            wait (LEDs == 16'd0);           // previous display off
            wait (LEDs != 16'd0);           // pattern on
            shown = LEDs;
            wait (LEDs == 16'd0);           // pattern hidden
            $display("[%0t] level %0d: pattern %h", $time, level, shown);
            if (shown !== pattern[15:0]) begin
                errors = errors + 1;
                $display("FAIL: LEDs showed %h, x19 = %h", shown, pattern[15:0]);
            end
            if (correct)
                switches = shown;
            else begin
                wrong = 16'd0;
                for (i = 15; i >= 0; i = i - 1)
                    if (!shown[i]) wrong = 16'd1 << i;   // lowest LED not in pattern
                switches = wrong;
            end
        end
    endtask

    initial begin
        #100 rst = 0;

        // Game starts at once after reset
        wait (level == 2);
        wait (LEDs == 16'hFFFF);        // all LEDs on for 2 s: new game
        $display("[%0t] game started", $time);

        // Round 1: correct
        play_round(1'b1);
        wait (LEDs == 16'hFFFF);
        $display("[%0t] round 1 correct: all LEDs blink", $time);
        switches = 16'd0;

        // Round 2: wrong switch
        play_round(1'b0);
        wait (LEDs == (16'hF000 | level[15:0]));
        $display("[%0t] game over display %h (level %0d)", $time, LEDs, level);
        if (level != 3) begin
            errors = errors + 1;
            $display("FAIL: level %0d, expected 3", level);
        end

        // The display must stay for the 2 s hold
        #100_000;
        if (LEDs !== (16'hF000 | level[15:0])) begin
            errors = errors + 1;
            $display("FAIL: game over display not held, LEDs = %h", LEDs);
        end

        if (n_lui == 0 || n_blt == 0 || n_bge == 0) begin
            errors = errors + 1;
            $display("FAIL: new instruction not run (lui %0d, blt %0d, bge %0d)", n_lui, n_blt, n_bge);
        end

        $display("Checked lui %0d times, blt %0d times, bge %0d times", n_lui, n_blt, n_bge);
        if (errors == 0) $display("*** TEST PASSED ***");
        else             $display("*** TEST FAILED: %0d errors ***", errors);
        $finish;
    end

    initial begin
        #400_000_000;
        $display("*** TEST FAILED: timeout ***");
        $finish;
    end

endmodule
