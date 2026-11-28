/*
 * File: tb_SBoxTI_uniformity_phase2.v
 * Created Date: 2026-10-07 16:42:20
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Fri Oct 23 2026
 * Modified By: Masaki Morita
 */

`timescale 1ns / 1ps

module tb_SBoxTI_uniformity_phase2;

    reg clk = 0;
    always #5 clk = ~clk;

    reg [7:0] in1;
    reg [7:0] in2;
    reg [7:0] in3;
    reg [7:0] in4;

    reg [3:0] r1;
    reg [3:0] r2;
    reg [3:0] r3;
    reg [3:0] r4;
    reg [3:0] r5;

    wire [7:0] out1;
    wire [7:0] out2;
    wire [7:0] out3;

    SBox_TI dut (
        .clk  (clk),

        .in1  (in1),
        .in2  (in2),
        .in3  (in3),
        .in4  (in4),

        .r1   (r1),
        .r2   (r2),
        .r3   (r3),
        .r4   (r4),
        .r5   (r5),

        .out1 (out1),
        .out2 (out2),
        .out3 (out3)
    );


    reg [31:0] test_inputs [0:255];
    reg [19:0] inv_input_sharing;


    // 20-bit state -> 2^20 possible values
    // For one fixed true value, only 2^16 = 65536 valid    

    reg seen [0:1048575];

    integer i;
    integer r1_val;
    integer r2_val;
    integer idx;

    integer total_count;
    integer unique_count;
    integer duplicate_count;

    integer result_file;
    
    initial begin
        in1 = 0;
        in2 = 0;
        in3 = 0;
        in4 = 0;

        r1 = 0;
        r2 = 0;

        r3 = 0;
        r4 = 0;
        r5 = 0;

        total_count     = 0;
        unique_count    = 0;
        duplicate_count = 0;

        for (idx = 0; idx < 1048576; idx = idx + 1)
            seen[idx] = 1'b0;
        $readmemh(
            "SBoxTI_uniformity_phase2_inputs.mem",
            test_inputs
        );

        $display("[tb_SBoxTI_uniformity_phase2] SBox_TI Interface Uniformity Test 1");
        $display("[tb_SBoxTI_uniformity_phase2] Phase 1 -> Phase 2 GF24InverterTI");

        $display("[tb_SBoxTI_uniformity_phase2] Representative inputs : 256");
        $display("[tb_SBoxTI_uniformity_phase2] r1 values             : 16");
        $display("[tb_SBoxTI_uniformity_phase2] r2 values             : 16");
        $display("[tb_SBoxTI_uniformity_phase2] Expected cases        : 65536");
        $display("[tb_SBoxTI_uniformity_phase2] Expected unique states: 65536");

        for (i = 0; i < 256; i = i + 1) begin
            for (r1_val = 0; r1_val < 16; r1_val = r1_val + 1) begin
                for (r2_val = 0; r2_val < 16; r2_val = r2_val + 1) begin
                    @(negedge clk);

                    in1 = test_inputs[i][31:24];
                    in2 = test_inputs[i][23:16];
                    in3 = test_inputs[i][15:8];
                    in4 = test_inputs[i][7:0];

                    r1 = r1_val[3:0];
                    r2 = r2_val[3:0];

                    @(posedge clk);
                    #1;

                    inv_input_sharing = {dut.phase2_inv_in1, dut.phase2_inv_in2, dut.phase2_inv_in3, dut.phase2_inv_in4, dut.phase2_inv_in5};

                    if (seen[inv_input_sharing]) begin
                        duplicate_count = duplicate_count + 1;
                        if (duplicate_count <= 10) begin
                            $display("[tb_SBoxTI_uniformity_phase2] DUPLICATE: case=%0d sharing=%05h", total_count, inv_input_sharing);
                        end
                    end

                    else begin
                        seen[inv_input_sharing] = 1'b1;
                        unique_count = unique_count + 1;
                    end
                    total_count = total_count + 1;
                end
            end

            if ((i % 32) == 31) begin
                $display(
                    "Progress: %0d / 256 representatives (unique=%0d)",
                    i + 1,unique_count
                    );
            end

        end

        $display("[tb_SBoxTI_uniformity_phase2] Uniformity Test 1 Summary");
        $display("[tb_SBoxTI_uniformity_phase2] Total cases             : %0d / 65536", total_count);
        $display("[tb_SBoxTI_uniformity_phase2] Unique inverter sharings: %0d / 65536", unique_count);
        $display("[tb_SBoxTI_uniformity_phase2] Duplicates              : %0d",         duplicate_count);
        
        result_file = $fopen("test_result.txt", "w");
        if (total_count == 65536 && unique_count == 65536 && duplicate_count == 0) begin
            $display("[tb_SBoxTI_uniformity_phase2] SBOX TI INTERFACE UNIFORMITY TEST 1 PASS");
            $fdisplay(result_file, "PASS");
        end
        else begin
            $display("[tb_SBoxTI_uniformity_phase2] SBOX TI INTERFACE UNIFORMITY TEST 1 FAIL");
            $fdisplay(result_file, "FAIL");
        end

        $fclose(result_file);

        $finish;
    end

endmodule