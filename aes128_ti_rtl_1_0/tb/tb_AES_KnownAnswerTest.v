/*
 * File: tb_AES_KnownAnswerTest.v
 * Created Date: 2026-10-21 15:28:59
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Fri Oct 23 2026
 * Modified By: Masaki Morita
 */

`timescale 1ns/1ps

module tb_AES_KnownAnswerTest;
    reg clk = 1'b0;
    always #5 clk = ~clk; 

    reg reset_n = 1'b0;
    reg [127:0] i_key = 128'b0;
    reg i_key_valid = 1'b0;
    reg [127:0] i_plaintext = 128'b0;
    reg i_plaintext_valid = 1'b0;
    reg [511:0] i_init_random = 512'b0;
    reg [19:0] i_random = 20'b0;
    reg [7:0] mask1 = 8'b0, mask2 = 8'b0, mask3 = 8'b0;
    wire [127:0] o_ciphertext;
    wire o_ciphertext_valid, o_busy;

    AES128_TI_Core dut (
        .clk(clk), .reset_n(reset_n),
        .i_key(i_key), .i_key_valid(i_key_valid),
        .i_plaintext(i_plaintext), .i_plaintext_valid(i_plaintext_valid),
        .i_init_random(i_init_random), .i_random(i_random),
        .mask1(mask1), .mask2(mask2), .mask3(mask3),
        .o_ciphertext(o_ciphertext),
        .o_ciphertext_valid(o_ciphertext_valid), .o_busy(o_busy)
    );

    localparam [127:0] KEY_0 = 128'h000102030405060708090a0b0c0d0e0f;
    localparam [127:0] PT_0  = 128'h00112233445566778899aabbccddeeff;
    localparam [127:0] CT_0  = 128'h69c4e0d86a7b0430d8cdb78070b4c55a;

    localparam [127:0] KEY_1 = 128'h00000000000000000000000000000000;
    localparam [127:0] PT_1  = 128'h00000000000000000000000000000000;
    localparam [127:0] CT_1  = 128'h66e94bd4ef8a2c3b884cfa59ca342b2e;

    localparam [127:0] KEY_2 = 128'h2b7e151628aed2a6abf7158809cf4f3c;
    localparam [127:0] PT_2  = 128'h6bc1bee22e409f96e93d7e117393172a;
    localparam [127:0] CT_2  = 128'h3ad77bb40d7a3660a89ecaf32466ef97;

    integer mask_mode = 0;
    integer seed = 32'h12345678;
    integer tests = 0;
    integer failures = 0;
    integer j;

    always @(negedge clk) begin
        if (reset_n && mask_mode == 3) begin
            i_random = $random(seed); 
            mask1 = $random(seed);
            mask2 = $random(seed);
            mask3 = $random(seed);
        end
    end

    task run_kat;
        input integer vector_id;
        input [127:0] key;
        input [127:0] pt;
        input [127:0] expected;
        input integer mode;
        integer cycles;
        reg done;
        begin
            
            @(negedge clk);
            reset_n = 1'b0;
            i_key_valid = 1'b0;
            i_plaintext_valid = 1'b0;
            mask_mode = 0;
            i_random = 0;
            mask1 = 0;
            mask2 = 0;
            mask3 = 0;
            i_init_random = 0;
            i_key = key;
            i_plaintext = pt;

            repeat (3) @(posedge clk);
            @(negedge clk);
            case (mode)
                0: begin
                    i_init_random = 512'b0;
                    i_random = 20'b0;
                    mask1 = 8'h00; mask2 = 8'h00; mask3 = 8'h00;
                end
                1: begin
                    i_init_random = {16{32'h12345678}};
                    i_random = 20'hABCDE;
                    mask1 = 8'h35; mask2 = 8'hA7; mask3 = 8'h5C;
                end
                2: begin
                    i_init_random = {16{32'hAA55AA55}};
                    i_random = 20'h5A5A5;
                    mask1 = 8'hAA; mask2 = 8'h55; mask3 = 8'hFF;
                end
                3: begin
                    for (j = 0; j < 16; j = j + 1)
                        i_init_random[j*32 +: 32] = $random(seed);
                    i_random = $random(seed);
                    mask1 = $random(seed);
                    mask2 = $random(seed);
                    mask3 = $random(seed);
                end
                default: begin
                    $display("[tb_AES_KnownAnswerTest] FAIL: invalid mask mode %0d", mode);
                    $finish;
                end
            endcase
            mask_mode = mode;
            reset_n = 1'b1;

            @(negedge clk);
            i_key_valid = 1'b1;
            i_plaintext_valid = 1'b1;
            @(posedge clk); 
            @(negedge clk);
            i_key_valid = 1'b0;
            i_plaintext_valid = 1'b0;

            done = 1'b0;
            cycles = 0;
            begin : wait_for_result
                repeat (300) begin
                    @(posedge clk);
                    #1; 
                    cycles = cycles + 1;
                    if (o_ciphertext_valid) begin
                        done = 1'b1;
                        disable wait_for_result;
                    end
                end
            end

            tests = tests + 1;
            if (!done) begin
                failures = failures + 1;
                $display("[tb_AES_KnownAnswerTest] FAIL vector=%0d mask_mode=%0d: timeout (round=%0d cycle=%0d busy=%b)",
                         vector_id, mode, dut.round_counter, dut.cycle_counter, o_busy);
            end else if (o_ciphertext !== expected) begin
                failures = failures + 1;
                $display("[tb_AES_KnownAnswerTest] FAIL vector=%0d mask_mode=%0d: got=%032h expected=%032h (cycles=%0d)",
                         vector_id, mode, o_ciphertext, expected, cycles);
            end else begin
                $display("[tb_AES_KnownAnswerTest] PASS vector=%0d mask_mode=%0d: ciphertext=%032h (cycles=%0d)",
                         vector_id, mode, o_ciphertext, cycles);
            end
            mask_mode = 0;
        end
    endtask

    integer mode;
    integer result_file;

    initial begin
        $dumpfile("tb_AES_KnownAnswerTest.vcd");
        $dumpvars(0, tb_AES_KnownAnswerTest);

        for (mode = 0; mode < 4; mode = mode + 1) begin
            run_kat(0, KEY_0, PT_0, CT_0, mode);
            run_kat(1, KEY_1, PT_1, CT_1, mode);
            run_kat(2, KEY_2, PT_2, CT_2, mode);
        end

        result_file = $fopen("test_result.txt", "w");

        if (result_file == 0)
            $fatal(1, "Cannot open test_result.txt");

        if (failures == 0) begin
            $display("[tb_AES_KnownAnswerTest] PASS (%0d/%0d)", tests, tests);
            $fdisplay(result_file, "PASS");
        end
        else begin
            $display("[tb_AES_KnownAnswerTest] FAIL %0d/%0d", failures, tests);
            $fdisplay(result_file, "FAIL");
        end

        $fclose(result_file);
        $finish;
    end
endmodule
