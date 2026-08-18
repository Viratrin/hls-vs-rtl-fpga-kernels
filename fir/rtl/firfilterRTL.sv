`timescale 1ns / 1ps

module fir7_ksa #(
    parameter int TAPS   = 7,
    parameter int DATA_W = 16,
    parameter int COEF_W = 16,
    parameter int ACC_W  = 40,
    parameter logic signed [COEF_W-1:0] H [TAPS] = '{
        16'sd1, 16'sd2, 16'sd3, 16'sd4, 16'sd3, 16'sd2, 16'sd1
    }
)(
    input  logic                         clk,
    input  logic                         rst_n,
    input  logic                         valid_in,
    input  logic signed [DATA_W-1:0]     x_in,

    output logic                         valid_out,
    output logic signed [ACC_W-1:0]      y_out
);

    // Delay line 
    logic signed [DATA_W-1:0] x_d [TAPS-1:0];

    // Products
    logic signed [DATA_W+COEF_W-1:0] prod [TAPS-1:0];

    logic [ACC_W-1:0] acc [TAPS:0];
    assign acc[0] = '0;

    // 1-cycle latency
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            valid_out <= 1'b0;
        end else begin
            valid_out <= valid_in;
        end
    end

    // Shift register updates on valid_in
    integer k;
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            for (k = 0; k < TAPS; k++) begin
                x_d[k] <= '0;
            end
            y_out <= '0;
        end else if (valid_in) begin
            x_d[0] <= x_in;
            for (k = 1; k < TAPS; k++) begin
                x_d[k] <= x_d[k-1];
            end
            // y_out is registered below after combinational sum
            y_out <= $signed(acc[TAPS]);
        end
    end

    // Multiply current and delayed samples by coefficients
    genvar i;
    generate
        for (i = 0; i < TAPS; i++) begin : MULS
            assign prod[i] = x_d[i] * H[i];
        end
    endgenerate

    // Sum-of-products using KSA adders
    generate
        for (i = 0; i < TAPS; i++) begin : ACCUM
            logic [ACC_W-1:0] prod_ext;
            assign prod_ext = $signed(prod[i]);

            ksa_add #(.W(ACC_W)) add_i (
                .a   (acc[i]),
                .b   (prod_ext),
                .sum (acc[i+1])
            );
        end
    endgenerate

endmodule
