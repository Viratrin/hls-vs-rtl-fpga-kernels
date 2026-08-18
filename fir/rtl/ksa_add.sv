`timescale 1ns / 1ps


module ksa_add #(
    parameter int W = 40
)(
    input  logic [W-1:0] a,
    input  logic [W-1:0] b,
    output logic [W-1:0] sum
);

    logic [W-1:0] p0, g0;
    assign p0 = a ^ b;
    assign g0 = a & b;

    localparam int LEVELS = (W <= 1) ? 0 : $clog2(W);

    logic [LEVELS:0][W-1:0] p, g;
    assign p[0] = p0;
    assign g[0] = g0;

    genvar s, i;
    generate
        for (s = 1; s <= LEVELS; s++) begin : STAGE
            localparam int D = (1 << (s-1));
            for (i = 0; i < W; i++) begin : BIT
                if (i < D) begin
                    assign p[s][i] = p[s-1][i];
                    assign g[s][i] = g[s-1][i];
                end else begin
                    // (g,p) o (g',p') = (g | (p & g'), p & p')
                    assign p[s][i] = p[s-1][i] & p[s-1][i-D];
                    assign g[s][i] = g[s-1][i] | (p[s-1][i] & g[s-1][i-D]);
                end
            end
        end
    endgenerate

    logic [W:0] c;
    assign c[0] = 1'b0;

    generate
        for (i = 1; i <= W; i++) begin : CARRY
            assign c[i] = g[LEVELS][i-1];
        end
    endgenerate

    assign sum = p0 ^ c[W-1:0];

endmodule
