`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/13/2025 05:33:54 AM
// Design Name: 
// Module Name: popcountRTL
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


// popcount_tree.sv
// Fully-registered balanced reduction tree popcount.
// - II = 1 (accepts new input every cycle when valid_in is asserted)
// - Fixed latency = LEVELS + 1 cycles (LEVELS = $clog2(WIDTH))
// - Resource profile: LUT/FF dominated (no DSP/BRAM expected)

module popcountRTL #(
    parameter int WIDTH = 128
)(
    input  logic                       clk,
    input  logic                       rst_n,
    input  logic                       valid_in,
    input  logic [WIDTH-1:0]           x,

    output logic                       valid_out,
    output logic [$clog2(WIDTH+1)-1:0] y
);

    localparam int OUT_W  = $clog2(WIDTH+1);
    localparam int LEVELS = $clog2(WIDTH);

    // Tree storage: level 0 has WIDTH 1-bit values, upper levels store partial sums.
    logic [OUT_W-1:0] sum   [LEVELS:0][WIDTH-1:0];
    logic             vpipe [LEVELS:0];

    // Valid pipeline (one stage per level, plus output reg)
    always_ff @(posedge clk) begin
        if (!rst_n) vpipe[0] <= 1'b0;
        else        vpipe[0] <= valid_in;
    end

    // Level 0: cast bits to OUT_W and register
    genvar i;
    generate
        for (i = 0; i < WIDTH; i++) begin : L0
            always_ff @(posedge clk) begin
                if (!rst_n)
                    sum[0][i] <= '0;
                else if (valid_in)
                    sum[0][i] <= {{(OUT_W-1){1'b0}}, x[i]};
            end
        end
    endgenerate

    // Reduction levels: pairwise add, register each level
    genvar lvl, j;
    generate
        for (lvl = 1; lvl <= LEVELS; lvl++) begin : REDUCE
            // Number of valid elements at this level
            localparam int NUM_PREV = (WIDTH + (1 << (lvl-1)) - 1) >> (lvl-1);
            localparam int NUM_CUR  = (WIDTH + (1 <<  lvl    ) - 1) >>  lvl;

            always_ff @(posedge clk) begin
                if (!rst_n) vpipe[lvl] <= 1'b0;
                else        vpipe[lvl] <= vpipe[lvl-1];
            end

            for (j = 0; j < NUM_CUR; j++) begin : ADD
                always_ff @(posedge clk) begin
                    if (!rst_n)
                        sum[lvl][j] <= '0;
                    else if (vpipe[lvl-1]) begin
                        if ((2*j + 1) < NUM_PREV)
                            sum[lvl][j] <= sum[lvl-1][2*j] + sum[lvl-1][2*j+1];
                        else
                            sum[lvl][j] <= sum[lvl-1][2*j];
                    end
                end
            end
        end
    endgenerate

    // Output register
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            y         <= '0;
            valid_out <= 1'b0;
        end else begin
            valid_out <= vpipe[LEVELS];
            if (vpipe[LEVELS])
                y <= sum[LEVELS][0];
        end
    end

endmodule

