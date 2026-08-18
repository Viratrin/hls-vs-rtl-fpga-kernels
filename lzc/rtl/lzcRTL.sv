`timescale 1ns / 1ps

// Pipelined leading-zero count (LZC) using a hierarchical/tree composition.
// - II = 1 
// - Latency = $clog2(WIDTH) + 1 cycles
//
// Each group carries (nz, lz) where:
//   nz = group has any '1'
//   lz = leading zeros within the group (0..group_size)
// Combine upper/lower halves:
//   if upper.nz:  out = upper
//   else:         out.lz = half + lower.lz, out.nz = lower.nz

module lzc_tree #(
    parameter int WIDTH = 128
)(
    input  logic                       clk,
    input  logic                       rst_n,
    input  logic                       valid_in,
    input  logic [WIDTH-1:0]           x,

    output logic                       valid_out,
    output logic [$clog2(WIDTH+1)-1:0] lzc
);

    localparam int OUT_W  = $clog2(WIDTH+1);
    localparam int LEVELS = $clog2(WIDTH);

    logic                   nz   [LEVELS:0][WIDTH-1:0];
    logic [OUT_W-1:0]       lz   [LEVELS:0][WIDTH-1:0];
    logic                   vpipe[LEVELS:0];

    always_ff @(posedge clk) begin
        if (!rst_n) vpipe[0] <= 1'b0;
        else        vpipe[0] <= valid_in;
    end

    // Level 0: MSB-first mapping
    genvar i;
    generate
        for (i = 0; i < WIDTH; i++) begin : L0
            always_ff @(posedge clk) begin
                if (!rst_n) begin
                    nz[0][i] <= 1'b0;
                    lz[0][i] <= '0;
                end else if (valid_in) begin
                    logic x_bit;
                    x_bit   = x[WIDTH-1-i];
                    nz[0][i] <= x_bit;
                    lz[0][i] <= x_bit ? OUT_W'(0) : OUT_W'(1);
                end
            end
        end
    endgenerate

    // Reduction
    genvar lvl, j;
    generate
        for (lvl = 1; lvl <= LEVELS; lvl++) begin : REDUCE
            localparam int HALF     = (1 << (lvl-1));
            localparam int NUM_PREV = (WIDTH + HALF - 1) >> (lvl-1);
            localparam int NUM_CUR  = (WIDTH + (1<<lvl) - 1) >> lvl;

            always_ff @(posedge clk) begin
                if (!rst_n) vpipe[lvl] <= 1'b0;
                else        vpipe[lvl] <= vpipe[lvl-1];
            end

            for (j = 0; j < NUM_CUR; j++) begin : COMB
                always_ff @(posedge clk) begin
                    if (!rst_n) begin
                        nz[lvl][j] <= 1'b0;
                        lz[lvl][j] <= '0;
                    end else if (vpipe[lvl-1]) begin
                        logic nz_u, nz_l;
                        logic [OUT_W-1:0] lz_u, lz_l;

                        nz_u = nz[lvl-1][2*j];
                        lz_u = lz[lvl-1][2*j];

                        if ((2*j + 1) < NUM_PREV) begin
                            nz_l = nz[lvl-1][2*j+1];
                            lz_l = lz[lvl-1][2*j+1];
                        end else begin
                            nz_l = 1'b0;
                            lz_l = OUT_W'(HALF);
                        end

                        if (nz_u) begin
                            nz[lvl][j] <= 1'b1;
                            lz[lvl][j] <= lz_u;
                        end else begin
                            nz[lvl][j] <= nz_l;
                            lz[lvl][j] <= OUT_W'(HALF) + lz_l;
                        end
                    end
                end
            end
        end
    endgenerate

  
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            valid_out <= 1'b0;
            lzc       <= '0;
        end else begin
            valid_out <= vpipe[LEVELS];
            if (vpipe[LEVELS])
                lzc <= lz[LEVELS][0]; // WIDTH if all zeros
        end
    end

endmodule

