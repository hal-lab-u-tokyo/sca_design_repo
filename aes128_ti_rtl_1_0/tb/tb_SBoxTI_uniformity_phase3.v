/*
 * File: tb_SBoxTI_uniformity_phase3.v
 * Created Date: 2026-10-07 16:42:16
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Fri Oct 23 2026
 * Modified By: Masaki Morita
 */

`timescale 1ns / 1ps

module tb_SBoxTI_uniformity_phase3;

    localparam integer NUM_REPRESENTATIVES = 4096;
    localparam integer NUM_STATES          = 16777216; // 2^24
    localparam integer MASK_VALUES         = 16;
    localparam integer CASES_PER_REP       = 4096;     // 16^3
    localparam integer UNIQUE_PER_REP      = 256;      // 16^2
    localparam integer EXPECTED_CASES      = NUM_REPRESENTATIVES * CASES_PER_REP;
    localparam integer EXPECTED_UNIQUE     = NUM_REPRESENTATIVES * UNIQUE_PER_REP;
    localparam integer EXPECTED_DUPLICATES = EXPECTED_CASES - EXPECTED_UNIQUE;
    localparam integer EXPECTED_FREQUENCY  = 16;

    reg clk;
    reg [7:0] in1, in2, in3, in4;
    reg [3:0] r1, r2, r3, r4, r5;
    wire [7:0] out1, out2, out3;

    SBox_TI dut (
        .clk(clk),

        .in1(in1), 
        .in2(in2), 
        .in3(in3), 
        .in4(in4),

        .r1(r1), 
        .r2(r2), 
        .r3(r3), 
        .r4(r4), 
        .r5(r5),

        .out1(out1), 
        .out2(out2), 
        .out3(out3)
    );

    reg [31:0] upper_inputs [0:NUM_REPRESENTATIVES-1];
    reg [31:0] lower_inputs [0:NUM_REPRESENTATIVES-1];

    // Values >= 32 are explicitly flagged rather than wrapping to zero.
    reg [4:0] histogram [0:NUM_STATES-1];
    reg [23:0] sharing_index;

    integer i, k, r3_val, r4_val, r5_val;
    integer total_cases, unique_states, duplicate_count;
    integer histogram_errors, overflow_errors, representative_errors;
    integer rep_unique, rep_start_unique;
    integer upper_fail, lower_fail;
    integer result_file;
    reg [3:0] operand_xor, inverse_xor;

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    task clear_histogram;
        integer idx;
        begin
            for (idx = 0; idx < NUM_STATES; idx = idx + 1)
                histogram[idx] = 5'd0;
        end
    endtask

    task load_input;
        input [31:0] value;
        begin
            in1 = value[31:24];
            in2 = value[23:16];
            in3 = value[15:8];
            in4 = value[7:0];
        end
    endtask

    
    task record_state;
        input integer is_upper;
        begin
            if ((^sharing_index) === 1'bx) begin
                $display("[tb_SBoxTI_uniformity_phase3] FAIL: unknown joint state: upper=%0d rep=%0d r3=%h r4=%h r5=%h index=%h",
                         is_upper, i, r3, r4, r5, sharing_index);
                $fatal(1, "Unknown joint state (check .mem and DUT pipeline)");
            end

            total_cases = total_cases + 1;

            if (histogram[sharing_index] == 5'd0)
                unique_states = unique_states + 1;
            else
                duplicate_count = duplicate_count + 1;
            if (histogram[sharing_index] == 5'd31) begin
                overflow_errors = overflow_errors + 1;
                if (overflow_errors <= 10)
                    $display("[tb_SBoxTI_uniformity_phase3] FAIL: histogram overflow: index=%06h", sharing_index);
            end 
            else begin
                histogram[sharing_index] = histogram[sharing_index] + 5'd1;
            end
        end
    endtask

    
    
    task check_histogram;
        begin
            histogram_errors = 0;
            for (k = 0; k < NUM_STATES; k = k + 1) begin
                if (histogram[k] != 0 &&
                    histogram[k] != EXPECTED_FREQUENCY) begin
                    histogram_errors = histogram_errors + 1;
                    if (histogram_errors <= 10)
                        $display("[tb_SBoxTI_uniformity_phase3] FAIL: state=%06h frequency=%0d (expected %0d)",
                                 k, histogram[k], EXPECTED_FREQUENCY);
                end
            end
        end
    endtask

    task run_operand_test;
        input integer is_upper;
        begin
            clear_histogram();
            total_cases = 0;
            unique_states = 0;
            duplicate_count = 0;
            overflow_errors = 0;
            representative_errors = 0;
            r1 = 4'h0;
            r2 = 4'h0;

            for (i = 0; i < NUM_REPRESENTATIVES; i = i + 1) begin
                rep_start_unique = unique_states;

                for (r3_val = 0; r3_val < MASK_VALUES; r3_val = r3_val + 1)
                for (r4_val = 0; r4_val < MASK_VALUES; r4_val = r4_val + 1)
                for (r5_val = 0; r5_val < MASK_VALUES; r5_val = r5_val + 1) begin
                    @(negedge clk);
                    if (is_upper)
                        load_input(upper_inputs[i]);
                    else
                        load_input(lower_inputs[i]);

                    r1 = 4'h0;
                    r2 = 4'h0;
                    r3 = r3_val[3:0];
                    r4 = r4_val[3:0];
                    r5 = r5_val[3:0];

                    @(posedge clk);
                    @(posedge clk);
                    #1;

                    if (is_upper) begin
                        sharing_index = {
                            dut.p3_upper1, dut.p3_upper2, dut.p3_upper3,
                            dut.p3_inv_mask1, dut.p3_inv_mask2, dut.p3_inv_mask3
                            };
                        operand_xor = dut.p3_upper1 ^ dut.p3_upper2 ^
                                      dut.p3_upper3 ^ dut.p3_upper4;
                    end else begin
                        sharing_index = {
                            dut.p3_lower1, dut.p3_lower2, dut.p3_lower3,
                            dut.p3_inv_mask1, dut.p3_inv_mask2, dut.p3_inv_mask3
                            };
                        operand_xor = dut.p3_lower1 ^ dut.p3_lower2 ^ dut.p3_lower3 ^ dut.p3_lower4;
                    end
                    inverse_xor = dut.p3_inv_mask1 ^ dut.p3_inv_mask2 ^ dut.p3_inv_mask3 ^ dut.p3_inv_mask4;

                    if ((^operand_xor) === 1'bx || (^inverse_xor) === 1'bx)
                        $fatal(1, "Unknown fourth share/recombined value");

                    record_state(is_upper);
                end

                rep_unique = unique_states - rep_start_unique;
                if (rep_unique != UNIQUE_PER_REP) begin
                    representative_errors = representative_errors + 1;
                    if (representative_errors <= 10)
                        $display("[tb_SBoxTI_uniformity_phase3] FAIL: rep=%0d new states=%0d (expected %0d)",
                                 i, rep_unique, UNIQUE_PER_REP);
                end

                if (((i + 1) % 256) == 0)
                    $display("[tb_SBoxTI_uniformity_phase3] %s: Completed %0d / %0d representatives, unique states: %0d",
                             is_upper ? "Upper" : "Lower", i + 1, NUM_REPRESENTATIVES, unique_states);
            end

            check_histogram();
            $display("[tb_SBoxTI_uniformity_phase3] %s remasking summary",              is_upper ? "Upper" : "Lower");
            $display("[tb_SBoxTI_uniformity_phase3] Cases               : %0d / %0d",   total_cases, EXPECTED_CASES);
            $display("[tb_SBoxTI_uniformity_phase3] Unique states       : %0d / %0d",   unique_states, EXPECTED_UNIQUE);
            $display("[tb_SBoxTI_uniformity_phase3] Duplicates          : %0d / %0d",   duplicate_count, EXPECTED_DUPLICATES);
            $display("[tb_SBoxTI_uniformity_phase3] Histogram errors    : %0d",         histogram_errors);
            $display("[tb_SBoxTI_uniformity_phase3] Histogram overflows : %0d",         overflow_errors);
            $display("[tb_SBoxTI_uniformity_phase3] Representative errors: %0d",        representative_errors);

            if (total_cases == EXPECTED_CASES &&
                unique_states == EXPECTED_UNIQUE &&
                duplicate_count == EXPECTED_DUPLICATES &&
                histogram_errors == 0 &&
                overflow_errors == 0 &&
                representative_errors == 0
                ) begin
                
                    $display("[tb_SBoxTI_uniformity_phase3] %s REMASKING COVERAGE PASS", is_upper ? "UPPER" : "LOWER");
                    if (is_upper) 
                        upper_fail = 0;
                    else
                        lower_fail = 0;
                end 
                else begin
                    $display("[tb_SBoxTI_uniformity_phase3] %s REMASKING COVERAGE FAIL", is_upper ? "UPPER" : "LOWER");
                    if (is_upper) 
                        upper_fail = 1;
                    else          
                        lower_fail = 1;
            end
        end
    endtask

    initial begin
        in1 = 0; in2 = 0; in3 = 0; in4 = 0;
        r1 = 0; r2 = 0; r3 = 0; r4 = 0; r5 = 0;
        upper_fail = 1;
        lower_fail = 1;

        $readmemh("SBoxTI_uniformity_phase3_upper_inputs.mem", upper_inputs);
        $readmemh("SBoxTI_uniformity_phase3_lower_inputs.mem", lower_inputs);

        for (i = 0; i < NUM_REPRESENTATIVES; i = i + 1) begin
            if ((^upper_inputs[i]) === 1'bx ||
                (^lower_inputs[i]) === 1'bx)
                $fatal(1, "Invalid or missing .mem entry at i=%0d", i);
            if ((upper_inputs[i][31:24] ^ upper_inputs[i][23:16] ^
                 upper_inputs[i][15:8] ^ upper_inputs[i][7:0]) !== 8'h53)
                $fatal(1, "Upper representative does not recombine to 0x53: i=%0d", i);
            if ((lower_inputs[i][31:24] ^ lower_inputs[i][23:16] ^
                 lower_inputs[i][15:8] ^ lower_inputs[i][7:0]) !== 8'h53)
                $fatal(1, "Lower representative does not recombine to 0x53: i=%0d", i);
        end

        $display("[tb_SBoxTI_uniformity_phase3] SBox_TI Phase 2 -> Phase 3 remasking coverage");
        $display("[tb_SBoxTI_uniformity_phase3] NOTE: This is NOT a full TI joint-uniformity proof.");
        $display("[tb_SBoxTI_uniformity_phase3] Expected cases: %0d, unique: %0d, duplicates: %0d",
                 EXPECTED_CASES, EXPECTED_UNIQUE, EXPECTED_DUPLICATES);
        repeat (3) @(posedge clk);

        $display("[tb_SBoxTI_uniformity_phase3] --- Test 2A: upper x inverse ---");
        run_operand_test(1);

        $display("[tb_SBoxTI_uniformity_phase3] --- Test 2B: lower x inverse ---");
        run_operand_test(0);

        result_file = $fopen("test_result.txt", "w");
        if (result_file == 0)
            $fatal(1, "Cannot open test_result.txt");

        if (!upper_fail && !lower_fail) begin
            $display("[tb_SBoxTI_uniformity_phase3] SBOX TI PHASE3 REMASKING COVERAGE PASS");
            $fdisplay(result_file, "PASS");
        end else begin
            $display("[tb_SBoxTI_uniformity_phase3] SBOX TI PHASE3 REMASKING COVERAGE FAIL");
            $fdisplay(result_file, "FAIL");
        end
        $fclose(result_file);
        $finish;
    end
endmodule
