/*
 * File: tb_GF24MultiplierTI_uniformity.v
 * Created Date: 2026-10-01 17:54:25
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Fri Oct 23 2026
 * Modified By: Masaki Morita
 */

`timescale 1ns / 1ps

module tb_GF24MultiplierTI_uniformity;

    localparam integer NUMBER_OF_INPUT_STATES  = 16777216; // 2^24
    localparam integer NUMBER_OF_OUTPUT_STATES = 256;      // 2^8
    localparam integer EXPECTED_COUNT          = 65536;    // 2^16
    
    integer result_file;
    
    reg [3:0] a;
    reg [3:0] b;

    reg [3:0] a_share1;
    reg [3:0] a_share2;
    reg [3:0] a_share3;
    reg [3:0] a_share4;

    reg [3:0] b_share1;
    reg [3:0] b_share2;
    reg [3:0] b_share3;
    reg [3:0] b_share4;

    wire [3:0] X_i;
    wire [3:0] Y_i;
    wire [3:0] Z_i;
    wire [3:0] W_i;

    wire [3:0] K_i;
    wire [3:0] L_i;
    wire [3:0] M_i;
    wire [3:0] N_i;

    assign X_i = {a_share4[3], a_share3[3], a_share2[3], a_share1[3]};
    assign Y_i = {a_share4[2], a_share3[2], a_share2[2], a_share1[2]};
    assign Z_i = {a_share4[1], a_share3[1], a_share2[1], a_share1[1]};
    assign W_i = {a_share4[0], a_share3[0], a_share2[0], a_share1[0]};

    assign K_i = {b_share4[3], b_share3[3], b_share2[3], b_share1[3]};
    assign L_i = {b_share4[2], b_share3[2], b_share2[2], b_share1[2]};
    assign M_i = {b_share4[1], b_share3[1], b_share2[1], b_share1[1]};
    assign N_i = {b_share4[0], b_share3[0], b_share2[0], b_share1[0]};

    wire [2:0] A_o;
    wire [2:0] B_o;
    wire [2:0] C_o;
    wire [2:0] D_o;

    wire [3:0] p_share1;
    wire [3:0] p_share2;
    wire [3:0] p_share3;

    assign p_share1 = {A_o[0], B_o[0], C_o[0], D_o[0]};
    assign p_share2 = {A_o[1], B_o[1], C_o[1], D_o[1]};
    assign p_share3 = {A_o[2], B_o[2], C_o[2], D_o[2]};

    // p_share3 = output ^ p_share1 ^ p_share2

    wire [7:0] uniform_state;

    assign uniform_state = {p_share1, p_share2};

    wire [3:0] reconstructed_output;

    assign reconstructed_output = p_share1 ^ p_share2 ^ p_share3;

    GF24MultiplierTI dut (
        .X_i(X_i),
        .Y_i(Y_i),
        .Z_i(Z_i),
        .W_i(W_i),

        .K_i(K_i),
        .L_i(L_i),
        .M_i(M_i),
        .N_i(N_i),

        .A_o(A_o),
        .B_o(B_o),
        .C_o(C_o),
        .D_o(D_o)
    );

    integer histogram [0:NUMBER_OF_OUTPUT_STATES-1];

    integer input_state;
    integer state;

    integer diff;
    integer abs_diff;
    integer max_diff;
    integer sum_abs_diff;

    integer min_count;
    integer max_count;

    integer minimum_state;
    integer maximum_state;

    integer zero_count_states;
    integer correctness_fail;

    real error_percent;
    real max_error_percent;
    real avg_error_percent;

    reg [3:0] expected_output;

    initial begin
        a = 4'h5;
        b = 4'hA;

        a_share1 = 0;
        a_share2 = 0;
        a_share3 = 0;
        a_share4 = 0;

        b_share1 = 0;
        b_share2 = 0;
        b_share3 = 0;
        b_share4 = 0;

        correctness_fail = 0;

        for (state = 0; state < NUMBER_OF_OUTPUT_STATES; state = state + 1) begin
            histogram[state] = 0;
        end

        a_share1 = 4'h0;
        a_share2 = 4'h0;
        a_share3 = 4'h0;
        a_share4 = a;

        b_share1 = 4'h0;
        b_share2 = 4'h0;
        b_share3 = 4'h0;
        b_share4 = b;

        #1;

        expected_output = reconstructed_output;

        // => 24 free bits => 2^24 input sharings.

        for (input_state = 0; input_state < NUMBER_OF_INPUT_STATES; input_state = input_state + 1) begin
            a_share1 = input_state[ 3: 0];
            a_share2 = input_state[ 7: 4];
            a_share3 = input_state[11: 8];

            b_share1 = input_state[15:12];
            b_share2 = input_state[19:16];
            b_share3 = input_state[23:20];

            a_share4 = a ^ a_share1 ^ a_share2 ^ a_share3;
            b_share4 = b ^ b_share1 ^ b_share2 ^ b_share3;

            #1;

            if ((a_share1 ^ a_share2 ^ a_share3 ^ a_share4) !== a) begin
                $display("[tb_GF24MultiplierTI_uniformity] FAIL: invalid a sharing, state=%06h",
                    input_state[23:0]);
                $finish;
            end

            if ((b_share1 ^ b_share2 ^ b_share3 ^ b_share4) !== b) begin
                $display("[tb_GF24MultiplierTI_uniformity] FAIL: invalid b sharing, state=%06h",
                    input_state[23:0]);
                $finish;
            end

            if (reconstructed_output !== expected_output) begin
                correctness_fail = correctness_fail + 1;

                if (correctness_fail <= 10) begin
                    $display("[tb_GF24MultiplierTI_uniformity] FAIL state=%06h expected=%h got=%h",
                        input_state[23:0], expected_output, reconstructed_output);
                end
            end

            histogram[uniform_state] = histogram[uniform_state] + 1;
        end

        max_diff = 0;
        sum_abs_diff = 0;

        min_count = NUMBER_OF_INPUT_STATES;
        max_count = 0;

        minimum_state = 0;
        maximum_state = 0;

        zero_count_states = 0;
        max_error_percent = 0.0;

        for (state = 0; state < NUMBER_OF_OUTPUT_STATES; state = state + 1 ) begin
            diff = histogram[state] - EXPECTED_COUNT;

            if (diff < 0)
                abs_diff = -diff;
            else
                abs_diff = diff;

            sum_abs_diff = sum_abs_diff + abs_diff;

            if (abs_diff > max_diff)
                max_diff = abs_diff;

            if (histogram[state] < min_count) begin
                min_count = histogram[state];
                minimum_state = state;
            end

            if (histogram[state] > max_count) begin
                max_count = histogram[state];
                maximum_state = state;
            end

            if (histogram[state] == 0)
                zero_count_states = zero_count_states + 1;

            error_percent = (100.0 * diff) / EXPECTED_COUNT;

            if (error_percent < 0.0) begin
                if (-error_percent > max_error_percent)
                    max_error_percent = -error_percent;
            end
            else begin
                if (error_percent > max_error_percent)
                    max_error_percent = error_percent;
            end
        end

        avg_error_percent =(100.0 * sum_abs_diff) / (NUMBER_OF_OUTPUT_STATES * EXPECTED_COUNT);

        $display("[tb_GF24MultiplierTI_uniformity] GF24MultiplierTI uniformity summary");

        $display("[tb_GF24MultiplierTI_uniformity] Input a                  : %h",      a);
        $display("[tb_GF24MultiplierTI_uniformity] Input b                  : %h",      b);
        $display("[tb_GF24MultiplierTI_uniformity] Expected output          : %h",      expected_output);
        $display("[tb_GF24MultiplierTI_uniformity] Input sharing states     : %0d",     NUMBER_OF_INPUT_STATES);
        $display("[tb_GF24MultiplierTI_uniformity] Output sharing states    : %0d",     NUMBER_OF_OUTPUT_STATES);
        $display("[tb_GF24MultiplierTI_uniformity] Expected/state           : %0d",     EXPECTED_COUNT);
        $display("[tb_GF24MultiplierTI_uniformity] Minimum count            : %0d",     min_count);
        $display("[tb_GF24MultiplierTI_uniformity] Minimum-count state      : %02h",    minimum_state[7:0]);
        $display("[tb_GF24MultiplierTI_uniformity] Maximum count            : %0d",     max_count);
        $display("[tb_GF24MultiplierTI_uniformity] Maximum-count state      : %02h",    maximum_state[7:0]);
        $display("[tb_GF24MultiplierTI_uniformity] Count spread             : %0d",     max_count - min_count);
        $display("[tb_GF24MultiplierTI_uniformity] Zero-count states        : %0d",     zero_count_states);
        $display("[tb_GF24MultiplierTI_uniformity] Maximum abs. deviation   : %0d",     max_diff);
        $display("[tb_GF24MultiplierTI_uniformity] Average abs. deviation   : %.3f",    sum_abs_diff / 256.0);
        $display("[tb_GF24MultiplierTI_uniformity] Maximum abs. error       : %.4f %%", max_error_percent);
        $display("[tb_GF24MultiplierTI_uniformity] Average abs. error       : %.4f %%", avg_error_percent);
        $display("[tb_GF24MultiplierTI_uniformity] Correctness failures     : %0d",     correctness_fail);

        if (min_count == EXPECTED_COUNT &&
            max_count == EXPECTED_COUNT &&
            zero_count_states == 0 &&
            correctness_fail == 0
            ) begin
            
            $display("[tb_GF24MultiplierTI_uniformity] GF24MultiplierTI UNIFORMITY PASS");
            result_file = $fopen("test_result.txt", "w");
            $fdisplay(result_file, "PASS");
            $fclose(result_file);     
        end
        else begin
            $display("[tb_GF24MultiplierTI_uniformity] GF24MultiplierTI UNIFORMITY FAIL");
            result_file = $fopen("test_result.txt", "w");
            $fdisplay(result_file, "FAIL");
            $fclose(result_file);
        end

        $finish;
    end

endmodule