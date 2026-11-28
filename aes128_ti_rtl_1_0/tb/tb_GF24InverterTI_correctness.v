/*
 * File: tb_GF24InverterTI_correctness.v
 * Created Date: 2026-10-01 17:54:09
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Fri Oct 23 2026
 * Modified By: Masaki Morita
 */

`timescale 1ns / 1ps

module tb_GF24InverterTI_correctness;

    localparam integer MASK_TESTS_PER_INPUT = 100;
    integer result_file;

    reg  [3:0] a;
    wire [3:0] golden_p;

    reg [4:0] X_i;
    reg [4:0] Y_i;
    reg [4:0] Z_i;
    reg [4:0] W_i;

    wire [4:0] A_o;
    wire [4:0] B_o;
    wire [4:0] C_o;
    wire [4:0] D_o;

    wire [3:0] ti_p;

    integer ai;
    integer mask_test;
    integer pass_count;
    integer fail_count;

    assign ti_p = {
        ^A_o,
        ^B_o,
        ^C_o,
        ^D_o
    };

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
        begin

            X_i[0] = $urandom;
            X_i[1] = $urandom;
            X_i[2] = $urandom;
            X_i[3] = $urandom;
            X_i[4] = value[3] ^
                     X_i[0] ^
                     X_i[1] ^
                     X_i[2] ^
                     X_i[3];

            Y_i[0] = $urandom;
            Y_i[1] = $urandom;
            Y_i[2] = $urandom;
            Y_i[3] = $urandom;
            Y_i[4] = value[2] ^
                     Y_i[0] ^
                     Y_i[1] ^
                     Y_i[2] ^
                     Y_i[3];

            Z_i[0] = $urandom;
            Z_i[1] = $urandom;
            Z_i[2] = $urandom;
            Z_i[3] = $urandom;
            Z_i[4] = value[1] ^
                     Z_i[0] ^
                     Z_i[1] ^
                     Z_i[2] ^
                     Z_i[3];

            W_i[0] = $urandom;
            W_i[1] = $urandom;
            W_i[2] = $urandom;
            W_i[3] = $urandom;
            W_i[4] = value[0] ^
                     W_i[0] ^
                     W_i[1] ^
                     W_i[2] ^
                     W_i[3];

        end
    endtask

    initial begin

        pass_count = 0;
        fail_count = 0;

        #1;

        for (ai = 0; ai < 16; ai = ai + 1) begin

            a = ai[3:0];

            for (mask_test = 0;
                 mask_test < MASK_TESTS_PER_INPUT;
                 mask_test = mask_test + 1) begin

                generate_shares(a);

                #1;                

                if (^X_i !== a[3]) begin
                    $display("[tb_GF24InverterTI_correctness] FAIL: X share generation");
                    $finish;
                end

                if (^Y_i !== a[2]) begin
                    $display("[tb_GF24InverterTI_correctness] FAIL: Y share generation");
                    $finish;
                end

                if (^Z_i !== a[1]) begin
                    $display("[tb_GF24InverterTI_correctness] FAIL: Z share generation");
                    $finish;
                end

                if (^W_i !== a[0]) begin
                    $display("[tb_GF24InverterTI_correctness] FAIL: W share generation");
                    $finish;
                end

                if (ti_p !== golden_p) begin

                    fail_count = fail_count + 1;

                    $display(
                        "[tb_GF24InverterTI_correctness] FAIL input=%h expected =%h got=%h",
                        a,
                        golden_p,
                        ti_p
                    );

                end
                else begin
                    pass_count = pass_count + 1;
                end
            end
        end

        
        $display("[tb_GF24InverterTI_correctness] GF24InverterTI correctness");
        $display("[tb_GF24InverterTI_correctness] PASS : %0d", pass_count);
        $display("[tb_GF24InverterTI_correctness] FAIL : %0d", fail_count);
        

        if (fail_count == 0) begin
            $display("[tb_GF24InverterTI_correctness] GF24 INVERTER TI PASS");
            result_file = $fopen("test_result.txt", "w");
            $fdisplay(result_file, "PASS");
            $fclose(result_file); 
        end    
        else begin
            $display("[tb_GF24InverterTI_correctness] GF24 INVERTER TI FAIL");
            result_file = $fopen("test_result.txt", "w");
            $fdisplay(result_file, "FAIL");
            $fclose(result_file);     
        end
        $finish;
    end

endmodule
