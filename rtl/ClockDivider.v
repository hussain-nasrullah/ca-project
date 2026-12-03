`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: ClockDivider
// Description: 100 MHz board clock / DIVIDE = processor clock (default 1 MHz).
//              clk_out toggles every DIVIDE/2 input cycles.
//////////////////////////////////////////////////////////////////////////////////

module ClockDivider #(
    parameter DIVIDE = 100
)(
    input  wire clk_in,
    output reg  clk_out = 1'b0
);
    reg [6:0] count = 0;

    always @(posedge clk_in) begin
        if (count == DIVIDE/2 - 1) begin
            count   <= 0;
            clk_out <= ~clk_out;
        end else
            count <= count + 1;
    end

endmodule
