/*
 * File: tb_GF24InverterTI_uniformity.v
 * Created Date: 2026-10-01 17:54:15
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Fri Oct 23 2026
 * Modified By: Masaki Morita
 */

`timescale 1ns / 1ps

module tb_GF24InverterTI_uniformity;

    localparam integer NUMBER_OF_STATES = 65536;
    localparam integer TRIALS           = NUMBER_OF_STATES;
    localparam integer EXPECTED_COUNT   = 1;

    reg [3:0] a;

    integer result_file;

    reg [4:0] X_i;
    reg [4:0] Y_i;
    reg [4:0] Z_i;
    reg [4:0] W_i;

    wire [4:0] A_o;
    wire [4:0] B_o;
    wire [4:0] C_o;
    wire [4:0] D_o;

    wire [3:0] golden_p;
    wire [3:0] ti_p;

    assign ti_p = {^A_o, ^B_o, ^C_o, ^D_o};
    integer input_state;

    reg [3:0] input_share1;
    reg [3:0] input_share2;
    reg [3:0] input_share3;
    reg [3:0] input_share4;
    reg [3:0] input_share5;

    wire [3:0] p_share1;
    wire [3:0] p_share2;
    wire [3:0] p_share3;
    wire [3:0] p_share4;
    wire [3:0] p_share5;

    assign p_share1 = {A_o[0], B_o[0], C_o[0], D_o[0]};
    assign p_share2 = {A_o[1], B_o[1], C_o[1], D_o[1]};
    assign p_share3 = {A_o[2], B_o[2], C_o[2], D_o[2]};
    assign p_share4 = {A_o[3], B_o[3], C_o[3], D_o[3]};
    assign p_share5 = {A_o[4], B_o[4], C_o[4], D_o[4]};

    wire [15:0] uniform_state;
    assign uniform_state = {p_share1, p_share2, p_share3, p_share4};

    GF24InverterTI dut (
        .X_i(X_i), 
        .Y_i(Y_i), 
        .Z_i(Z_i), 
        .W_i(W_i), 
        .A_o(A_o), 
        .B_o(B_o), 
        .C_o(C_o), 
        .D_o(D_o)
    );

    GF24Inverter golden_dut (
        .a_i(a),
        .inv_o(golden_p)
    );

    task generate_shares;
        input [3:0] value;

        reg [31:0] random_value;
        reg [3:0] input_share1;
        reg [3:0] input_share2;
        reg [3:0] input_share3;
        reg [3:0] input_share4;
        reg [3:0] input_share5;

        begin
            random_value = $urandom;

            input_share1 = random_value[3:0];
            input_share2 = random_value[7:4];
            input_share3 = random_value[11:8];
            input_share4 = random_value[15:12];

            input_share5 =value ^ input_share1 ^ input_share2 ^ input_share3 ^ input_share4;

            X_i = {input_share5[3], input_share4[3], input_share3[3], input_share2[3], input_share1[3]};
            Y_i = {input_share5[2], input_share4[2], input_share3[2], input_share2[2], input_share1[2]};
            Z_i = {input_share5[1], input_share4[1], input_share3[1], input_share2[1], input_share1[1]};

            W_i = {input_share5[0], input_share4[0], input_share3[0], input_share2[0], input_share1[0]};
        end
        endtask

    

    integer histogram [0:NUMBER_OF_STATES-1];
    integer state;
    integer trial;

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

    initial begin
        a = 4'h5;

        X_i = 5'b0;
        Y_i = 5'b0;
        Z_i = 5'b0;
        W_i = 5'b0;

        correctness_fail = 0;

        for (state = 0; state < NUMBER_OF_STATES; state = state + 1) begin
            histogram[state] = 0;
        end

    
        for (input_state = 0; input_state < NUMBER_OF_STATES; input_state = input_state + 1) begin
            input_share1 = input_state[3:0];
            input_share2 = input_state[7:4];
            input_share3 = input_state[11:8];
            input_share4 = input_state[15:12];

            input_share5 =a ^ input_share1 ^ input_share2 ^ input_share3 ^ input_share4;

            X_i = {input_share5[3], input_share4[3], input_share3[3], input_share2[3], input_share1[3]};
            Y_i = {input_share5[2], input_share4[2], input_share3[2], input_share2[2], input_share1[2]};
            Z_i = {input_share5[1], input_share4[1], input_share3[1], input_share2[1], input_share1[1]};
            W_i = {input_share5[0], input_share4[0], input_share3[0], input_share2[0], input_share1[0]};

            #1;

            if ({^X_i, ^Y_i, ^Z_i, ^W_i} !== a) begin
                $display("[tb_GF24InverterTI_uniformity] FAIL: invalid input sharing, state=%04h", input_state[15:0]);
                $finish;
            end

            if (ti_p !== golden_p) begin
                correctness_fail = correctness_fail + 1;

                if (correctness_fail <= 10) begin
                    $display("[tb_GF24InverterTI_uniformity] FAIL state=%04h expected=%h got=%h", input_state[15:0], golden_p, ti_p);
                end
            end

            histogram[uniform_state] = histogram[uniform_state] + 1;
        end


        max_diff = 0;
        sum_abs_diff = 0;

        min_count = TRIALS;
        max_count = 0;

        minimum_state = 0;
        maximum_state = 0;

        zero_count_states = 0;
        max_error_percent = 0.0;

        for (state = 0; state < NUMBER_OF_STATES; state = state + 1) begin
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

        avg_error_percent = (100.0 * sum_abs_diff) / (NUMBER_OF_STATES * EXPECTED_COUNT);

        $display("[tb_GF24InverterTI_uniformity] GF24InverterTI uniformity summary");

        $display("[tb_GF24InverterTI_uniformity] Input                    : %h",        a);
        $display("[tb_GF24InverterTI_uniformity] Expected output          : %h",        golden_p);
        $display("[tb_GF24InverterTI_uniformity] Trials                   : %0d",       TRIALS);
        $display("[tb_GF24InverterTI_uniformity] Number of states         : %0d",       NUMBER_OF_STATES);
        $display("[tb_GF24InverterTI_uniformity] Expected/state           : %0d",       EXPECTED_COUNT);
        $display("[tb_GF24InverterTI_uniformity] Minimum count            : %0d",       min_count);
        $display("[tb_GF24InverterTI_uniformity] Minimum-count state      : %04h",      minimum_state[15:0]);
        $display("[tb_GF24InverterTI_uniformity] Maximum count            : %0d",       max_count);
        $display("[tb_GF24InverterTI_uniformity] Maximum-count state      : %04h",      maximum_state[15:0]);
        $display("[tb_GF24InverterTI_uniformity] Count spread             : %0d",       max_count - min_count);
        $display("[tb_GF24InverterTI_uniformity] Zero-count states        : %0d",       zero_count_states);
        $display("[tb_GF24InverterTI_uniformity] Maximum abs. deviation   : %0d",       max_diff);
        $display("[tb_GF24InverterTI_uniformity] Average abs. deviation   : %.3f",      sum_abs_diff / 65536.0);
        $display("[tb_GF24InverterTI_uniformity] Maximum abs. error       : %.4f %%",   max_error_percent);
        $display("[tb_GF24InverterTI_uniformity] Average abs. error       : %.4f %%",   avg_error_percent);
        $display("[tb_GF24InverterTI_uniformity] Correctness failures     : %0d",       correctness_fail);

        if (min_count == EXPECTED_COUNT && 
            max_count == EXPECTED_COUNT && 
            zero_count_states == 0      && 
            correctness_fail == 0
            ) begin
            $display("[tb_GF24InverterTI_uniformity] GF24InverterTI UNIFORMITY PASS");
            result_file = $fopen("test_result.txt", "w");
            $fdisplay(result_file, "PASS");
            $fclose(result_file);        
        end
        else begin
            $display("[tb_GF24InverterTI_uniformity] GF24InverterTI UNIFORMITY FAIL");
            result_file = $fopen("test_result.txt", "w");
            $fdisplay(result_file, "FAIL");
            $fclose(result_file);        
        end

        $finish;
    end

endmodule