/*
 * File: tb_top.v
 * Created Date: 2026-10-22 14:42:15
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Fri Oct 23 2026
 * Modified By: Masaki Morita
 */

`timescale 1ns/1ps

module tb_top;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg reset_n = 1'b0;
    reg start = 1'b0;
    reg [127:0] i_key = 0;
    reg [127:0] i_plaintext = 0;
    reg seed_valid = 1'b0;
    reg [63:0] seed = 0;

    wire [127:0] o_ciphertext;
    wire o_ciphertext_valid, busy, ready;

    aes128_ti_top dut (
        .clk(clk), 
        .reset_n(reset_n), 
        .start(start),
        .i_key(i_key), 
        .i_plaintext(i_plaintext),
        .seed_valid(seed_valid), 
        .seed(seed),
        .o_ciphertext(o_ciphertext),
        .o_ciphertext_valid(o_ciphertext_valid),
        .busy(busy), 
        .ready(ready)
    );

    localparam [127:0] KEY = 128'h000102030405060708090a0b0c0d0e0f;
    localparam [127:0] PT  = 128'h00112233445566778899aabbccddeeff;
    localparam [127:0] CT  = 128'h69c4e0d86a7b0430d8cdb78070b4c55a;
    localparam integer RUN_WORDS = 246;
    localparam integer INIT_WORDS = 12;
    localparam [1:0] IDLE = 2'd0, FILL = 2'd1, RUN = 2'd3;

    integer errors = 0;
    integer fill_count = 0;
    integer run_count = 0;
    integer total_cycles = 0;
    integer result_file;
    reg [63:0] prng_at_run_start = 0;
    reg seen_run = 0;
    reg seen_result = 0;
    reg [43:0] expected_word [0:RUN_WORDS-1];
    reg [43:0] expected_init [0:INIT_WORDS-1];
    integer k;

    task fail;
        input [255:0] message;
        begin
            errors = errors + 1;
            $display("[tb_top] FAIL: %0s", message);
        end
    endtask

    always @(posedge clk) begin
        if (reset_n) begin
            total_cycles = total_cycles + 1;
            
            if (total_cycles > 650) begin
                $display("[tb_top] FAIL: timeout");

                result_file = $fopen("test_result.txt", "w");

                if (result_file != 0) begin
                    $fdisplay(result_file, "FAIL");
                    $fclose(result_file);
                end

                $fatal(1);
            end

            if (dut.phase == FILL) begin
                if (dut.prng_enable !== 1'b1)
                    fail("PRNG not enabled in FILL");
                if (dut.fill_idx !== fill_count)
                    fail("fill_idx mismatch");
                if (fill_count < INIT_WORDS)
                    expected_init[fill_count] = dut.prng_word;
                else if (fill_count < INIT_WORDS + RUN_WORDS)
                    expected_word[fill_count - INIT_WORDS] = dut.prng_word;
                else
                    fail("too many FILL cycles");
                fill_count = fill_count + 1;
            end

            if (dut.phase == RUN) begin
                if (!seen_run) begin
                    seen_run = 1;
                    prng_at_run_start = dut.u_prng.state;
                    if (fill_count != INIT_WORDS + RUN_WORDS)
                        fail("FILL count is not 258");
                    for (k = 0; k < INIT_WORDS; k = k + 1)
                        if (dut.init_buffer[k*44 +: 44] !== expected_init[k])
                            fail("initial mask buffer mismatch");
                    for (k = 0; k < RUN_WORDS; k = k + 1)
                        if (dut.runtime_mem[k] !== expected_word[k])
                            fail("runtime memory content mismatch");
                end

                if (dut.prng_enable !== 1'b0)
                    fail("PRNG enabled during RUN");
                if (dut.u_prng.state !== prng_at_run_start)
                    fail("PRNG state changed during RUN");

                if (dut.core_busy) begin
                    if (run_count >= RUN_WORDS)
                        fail("more than 246 core_busy cycles");
                    else begin
                        if (dut.read_idx !== run_count)
                            fail("read_idx not sequential");
                        if (dut.runtime_word !== expected_word[run_count])
                            fail("runtime_word does not match generated word");
                        if (dut.u_core.round_counter < 10 &&
                            dut.read_idx !== (23 * dut.u_core.round_counter + dut.u_core.cycle_counter))
                            fail("read_idx / AES counter mismatch");
                    end
                    run_count = run_count + 1;
                end
            end
        end
    end

    initial begin
        repeat (5) @(negedge clk);
        reset_n = 1;

        @(negedge clk);
            seed = 64'h123456789ABCDEF0;
            seed_valid = 1;
        @(negedge clk);
            seed_valid = 0;

        @(negedge clk);
            i_key = KEY;
            i_plaintext = PT;
            start = 1;
        @(negedge clk);
            start = 0;

        begin : wait_result
            repeat (650) begin
                @(negedge clk);
                if (o_ciphertext_valid) begin
                    seen_result = 1;
                    if (o_ciphertext !== CT)
                        fail("AES ciphertext mismatch");
                    disable wait_result;
                end
            end
        end

        if (!seen_result)
            fail("ciphertext_valid timeout");
        if (!seen_run)
            fail("RUN never started");
        if (fill_count != 258)
            fail("FILL was not 258 cycles");
        if (run_count != RUN_WORDS)
            fail("AES busy cycle count was not 246");

        $display("[tb_top] FILL cycles: %0d, AES busy cycles: %0d",
                fill_count, run_count);

        result_file = $fopen("test_result.txt", "w");

        if (result_file == 0) begin
            $display("[tb_top] ERROR: Cannot open test_result.txt");
            $fatal(1);
        end

        if (errors == 0) begin
            $display("[tb_top] PASS random fill, buffer, PRNG stop, 246-cycle supply, AES KAT");
            $fdisplay(result_file, "PASS");
        end
        else begin
            $display("[tb_top] FAIL %0d errors", errors);
            $fdisplay(result_file, "FAIL");
        end

        $fclose(result_file);
        $finish;
    end

endmodule