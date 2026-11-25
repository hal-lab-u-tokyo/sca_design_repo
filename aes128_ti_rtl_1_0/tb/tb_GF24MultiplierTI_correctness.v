/*
 * File: tb_GF24MultiplierTI_correctness.v
 * Created Date: 2026-10-01 17:54:19
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Fri Oct 23 2026
 * Modified By: Masaki Morita
 */

`timescale 1ns / 1ps

module tb_GF24MultiplierTI_correctness;

    localparam integer MASK_TESTS_PER_INPUT = 100;
    integer result_file;

    reg  [3:0] a;
    reg  [3:0] b;
    wire [3:0] golden_p;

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

    wire [2:0] A_o;
    wire [2:0] B_o;
    wire [2:0] C_o;
    wire [2:0] D_o;

    wire [3:0] ti_p;

    integer ai;
    integer bi;
    integer mask_test;

    integer pass_count;
    integer fail_count;

    assign X_i = {a_share4[3], a_share3[3], a_share2[3], a_share1[3]};
    assign Y_i = {a_share4[2], a_share3[2], a_share2[2], a_share1[2]};
    assign Z_i = {a_share4[1], a_share3[1], a_share2[1], a_share1[1]};
    assign W_i = {a_share4[0], a_share3[0], a_share2[0], a_share1[0]};

    assign K_i = {b_share4[3], b_share3[3], b_share2[3], b_share1[3]};
    assign L_i = {b_share4[2], b_share3[2], b_share2[2], b_share1[2]};
    assign M_i = {b_share4[1], b_share3[1], b_share2[1], b_share1[1]};
    assign N_i = {b_share4[0], b_share3[0], b_share2[0], b_share1[0]};

    assign ti_p = {^A_o, ^B_o, ^C_o, ^D_o};

    GF24Multiplier golden_dut (
        .a_i(a),
        .b_i(b),
        .p_o(golden_p)
    );

    GF24MultiplierTI ti_dut (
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

    task generate_shares;
        input [3:0] value_a;
        input [3:0] value_b;
        begin
            a_share1 = $urandom;
            a_share2 = $urandom;
            a_share3 = $urandom;
            a_share4 = value_a ^ a_share1 ^ a_share2 ^ a_share3;

            b_share1 = $urandom;
            b_share2 = $urandom;
            b_share3 = $urandom;
            b_share4 = value_b ^ b_share1 ^ b_share2 ^ b_share3;
        end
    endtask

    initial begin
        a = 4'h0;
        b = 4'h0;

        a_share1 = 4'h0;
        a_share2 = 4'h0;
        a_share3 = 4'h0;
        a_share4 = 4'h0;

        b_share1 = 4'h0;
        b_share2 = 4'h0;
        b_share3 = 4'h0;
        b_share4 = 4'h0;

        pass_count = 0;
        fail_count = 0;

        #1;

        for (ai = 0; ai < 16; ai = ai + 1) begin
            for (bi = 0; bi < 16; bi = bi + 1) begin
                a = ai[3:0];
                b = bi[3:0];

                for (mask_test = 0; mask_test < MASK_TESTS_PER_INPUT; mask_test = mask_test + 1) begin
                    generate_shares(ai[3:0], bi[3:0]);

                    #1;

                    if ((a_share1 ^ a_share2 ^ a_share3 ^ a_share4) !== a) begin
                        $display("[tb_GF24MultiplierTI_correctness] FAIL: invalid shares for a=%h", a);
                        $finish;
                    end

                    if ((b_share1 ^ b_share2 ^ b_share3 ^ b_share4) !== b) begin
                        $display("[tb_GF24MultiplierTI_correctness] FAIL: invalid shares for b=%h", b);
                        $finish;
                    end

                    if (ti_p === golden_p) begin
                        pass_count = pass_count + 1;
                    end
                    else begin
                        fail_count = fail_count + 1;

                        $display("[tb_GF24MultiplierTI_correctness] FAIL a=%h b=%h golden=%h ti=%h",
                            a, b, golden_p, ti_p
                        );

                        $display(
                            "[tb_GF24MultiplierTI_correctness]   a shares: %h %h %h %h",
                            a_share1, a_share2,a_share3, a_share4
                        );

                        $display(
                            "[tb_GF24MultiplierTI_correctness]   b shares: %h %h %h %h",
                            b_share1, b_share2, b_share3, b_share4
                        );

                        $display(
                            "[tb_GF24MultiplierTI_correctness]   TI outputs: A=%b B=%b C=%b D=%b",
                            A_o, B_o, C_o, D_o
);
                    end
                end
            end
        end

        $display("[tb_GF24MultiplierTI_correctness] GF24MultiplierTI correctness test");
        $display("[tb_GF24MultiplierTI_correctness] PASS: %0d", pass_count);
        $display("[tb_GF24MultiplierTI_correctness] FAIL: %0d", fail_count);

        if (fail_count == 0) begin
            $display("[tb_GF24MultiplierTI_correctness] GF24 MULTIPLIER TI PASS");
            result_file = $fopen("test_result.txt", "w");
            $fdisplay(result_file, "PASS");
            $fclose(result_file); 
        end    
        else begin
            $display("[tb_GF24MultiplierTI_correctness] GF24 MULTIPLIER TI FAIL");
            result_file = $fopen("test_result.txt", "w");
            $fdisplay(result_file, "FAIL");
            $fclose(result_file);     
        end
        $finish;
    end

endmodule
