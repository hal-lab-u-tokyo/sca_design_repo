/*
 * File: tb_GF24MultiplierTI_noncompleteness.v
 * Created Date: 2026-10-01 17:54:21
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Fri Oct 23 2026
 * Modified By: Masaki Morita
 */

`timescale 1ns / 1ps

module tb_GF24MultiplierTI_noncompleteness;

    localparam integer RANDOM_CONTEXTS = 1000;
    integer result_file;

    reg [31:0] input_shares;

    wire [3:0] X_i = input_shares[3:0];
    wire [3:0] Y_i = input_shares[7:4];
    wire [3:0] Z_i = input_shares[11:8];
    wire [3:0] W_i = input_shares[15:12];

    wire [3:0] K_i = input_shares[19:16];
    wire [3:0] L_i = input_shares[23:20];
    wire [3:0] M_i = input_shares[27:24];
    wire [3:0] N_i = input_shares[31:28];

    wire [2:0] A_o;
    wire [2:0] B_o;
    wire [2:0] C_o;
    wire [2:0] D_o;

    wire [11:0] output_bits = {D_o, C_o, B_o, A_o};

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
    
    reg [31:0] dependency_mask [0:11];

    reg [11:0] output_before;
    reg [11:0] output_after;

    integer context_index;
    integer input_index;
    integer output_index;
    integer variable_index;
    integer share_index;

    integer pass_count;
    integer fail_count;
    integer all_shares_dependent;

    task write_output_name;
        input integer index;
        begin
            case (index)
                 0: $write("A1");
                 1: $write("A2");
                 2: $write("A3");
                 3: $write("B1");
                 4: $write("B2");
                 5: $write("B3");
                 6: $write("C1");
                 7: $write("C2");
                 8: $write("C3");
                 9: $write("D1");
                10: $write("D2");
                11: $write("D3");
                default: $write("UNKNOWN");
            endcase
        end
    endtask

    task write_variable_name;
        input integer index;
        begin
            case (index)
                0: $write("X");
                1: $write("Y");
                2: $write("Z");
                3: $write("W");
                4: $write("K");
                5: $write("L");
                6: $write("M");
                7: $write("N");
                default: $write("UNKNOWN");
            endcase
        end
    endtask

    

    initial begin
        input_shares = 32'h00000000;

        pass_count = 0;
        fail_count = 0;

        for (output_index = 0;
             output_index < 12;
             output_index = output_index + 1) begin
            dependency_mask[output_index] = 32'h00000000;
        end

        #1;

        

        

        

        

        for (context_index = 0;
             context_index < RANDOM_CONTEXTS;
             context_index = context_index + 1) begin

            input_shares = $urandom;
            #1;

            for (input_index = 0;
                 input_index < 32;
                 input_index = input_index + 1) begin

                output_before = output_bits;

                input_shares[input_index] =
                    ~input_shares[input_index];

                #1;

                output_after = output_bits;

                for (output_index = 0;
                     output_index < 12;
                     output_index = output_index + 1) begin

                    if (output_after[output_index] !==
                        output_before[output_index]) begin

                        dependency_mask[output_index][input_index] = 1'b1;
                    end
                end

                input_shares[input_index] =
                    ~input_shares[input_index];

                #1;
            end
        end

        $display("[tb_GF24MultiplierTI_noncompleteness] GF24MultiplierTI non-completeness dependency map");
        $display("[tb_GF24MultiplierTI_noncompleteness] 0 = no dependency observed");
        $display("[tb_GF24MultiplierTI_noncompleteness] 1 = dependency observed");

        for (output_index = 0; output_index < 12; output_index = output_index + 1) begin

            for (variable_index = 0; variable_index < 8; variable_index = variable_index + 1) begin

                all_shares_dependent = 1;

                write_output_name(output_index);
                $write(" <- ");
                write_variable_name(variable_index);
                $write(" shares: ");

                for (share_index = 0; share_index < 4; share_index = share_index + 1) begin
                    $write("%0d", dependency_mask[output_index][4 * variable_index + share_index]);

                    if (dependency_mask[output_index][4 * variable_index + share_index]== 1'b0) begin
                        all_shares_dependent = 0;
                    end
                end

                if (all_shares_dependent) begin
                    $display("[tb_GF24MultiplierTI_noncompleteness]   FAIL: all four shares are used");
                    fail_count = fail_count + 1;
                end
                else begin
                    $write("  PASS: missing share(s)");

                    for (share_index = 0; share_index < 4; share_index = share_index + 1) begin
                        if (dependency_mask[output_index][4 * variable_index + share_index] == 1'b0) begin
                            $write(" %0d", share_index + 1);
                        end
                    end

                    pass_count = pass_count + 1;
                end
            end
        end

        $display("[tb_GF24MultiplierTI_noncompleteness] Non-completeness summary");
        $display("[tb_GF24MultiplierTI_noncompleteness] PASS: %0d / 96", pass_count);
        $display("[tb_GF24MultiplierTI_noncompleteness] FAIL: %0d / 96", fail_count);

        if (fail_count == 0) begin
            $display("[tb_GF24MultiplierTI_noncompleteness] GF24 MULTIPLIER TI NON-COMPLETENESS PASS");
            result_file = $fopen("test_result.txt", "w");
            $fdisplay(result_file, "PASS");
            $fclose(result_file);     
        end
        else begin
            $display("[tb_GF24MultiplierTI_noncompleteness] GF24 MULTIPLIER TI NON-COMPLETENESS FAIL");
            result_file = $fopen("test_result.txt", "w");
            $fdisplay(result_file, "FAIL");
            $fclose(result_file);
        end
        $finish;
    end

endmodule