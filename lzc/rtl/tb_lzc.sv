`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/13/2025 08:52:00 PM
// Design Name: 
// Module Name: tb_lzc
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


// tb_lzc_tree.sv
// Self-checking testbench for lzc_tree (pipelined, valid_in/valid_out).
// - Drives random and directed vectors.
// - Computes expected LZC in software.
// - Tracks pipeline latency automatically by measuring first response.
// - Reports mismatches with full context.

`timescale 1ns/1ps

`timescale 1ns/1ps

module tb_lzc_tree;

    localparam int WIDTH = 128;
    localparam int OUT_W = $clog2(WIDTH+1);

    logic                   clk;
    logic                   rst_n;
    logic                   valid_in;
    logic [WIDTH-1:0]       x;
    logic                   valid_out;
    logic [OUT_W-1:0]       lzc;

    // DUT
    lzc_tree #(.WIDTH(WIDTH)) dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .valid_in  (valid_in),
        .x         (x),
        .valid_out (valid_out),
        .lzc       (lzc)
    );

    // Clock: 100 MHz
    initial clk = 0;
    always #5 clk = ~clk;

    // Reference model: leading zero count
    function integer lzc_ref(input logic [WIDTH-1:0] v);
        integer cnt;
        cnt = 0;
        for (int i = WIDTH-1; i >= 0; i--) begin
            if (v[i] == 1'b0)
                cnt++;
            else
                break;
        end
        return cnt;
    endfunction

    // Expected results queue
    integer exp_q[$];

    integer measured_latency;
    integer cycles_since_first_push;
    bit     latency_known;

    task push_vec(input logic [WIDTH-1:0] v);
        x        <= v;
        valid_in <= 1'b1;
        exp_q.push_back(lzc_ref(v));
    endtask

    task idle_cycle();
        valid_in <= 1'b0;
        x        <= '0;
    endtask

    // Checker
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            exp_q.delete();
            measured_latency        <= 0;
            cycles_since_first_push <= 0;
            latency_known           <= 0;
        end else begin
            if (!latency_known && exp_q.size() != 0)
                cycles_since_first_push <= cycles_since_first_push + 1;

            if (valid_out) begin
                integer exp;

                if (exp_q.size() == 0) begin
                    $error("valid_out asserted with empty expected queue");
                    $finish;
                end

                exp = exp_q.pop_front();

                if (!latency_known) begin
                    measured_latency = cycles_since_first_push;
                    latency_known = 1;
                    $display("Measured latency = %0d cycles", measured_latency);
                end

                if (lzc !== exp[OUT_W-1:0]) begin
                    $error("Mismatch! x=%h exp=%0d got=%0d",
                           x, exp, lzc);
                    $finish;
                end
            end
        end
    end

    // Stimulus
    initial begin
        rst_n    = 0;
        valid_in = 0;
        x        = '0;

        repeat (5) @(posedge clk);
        rst_n = 1;
        @(posedge clk);

        // Directed tests
        push_vec('0); @(posedge clk); idle_cycle();
        push_vec({1'b1,{(WIDTH-1){1'b0}}}); @(posedge clk); idle_cycle();
        push_vec({{(WIDTH-1){1'b0}},1'b1}); @(posedge clk); idle_cycle();

        // Sparse ones
        for (int k = 0; k < WIDTH; k += 17) begin
            logic [WIDTH-1:0] v = '0;
            v[k] = 1'b1;
            push_vec(v);
            @(posedge clk);
        end

        idle_cycle();

        // Random stream (II = 1)
        for (int i = 0; i < 200; i++) begin
            logic [WIDTH-1:0] r;
            r = { $urandom(), $urandom(), $urandom(), $urandom() };
            push_vec(r);
            @(posedge clk);
        end

        // Flush pipeline
        repeat (50) begin
            idle_cycle();
            @(posedge clk);
        end

        if (exp_q.size() != 0) begin
            $error("Pipeline not fully flushed (%0d items left)", exp_q.size());
            $finish;
        end

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule


