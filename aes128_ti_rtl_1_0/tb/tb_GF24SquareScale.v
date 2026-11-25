/*
 * File: tb_GF24SquareScale.v
 * Created Date: 2026-10-01 17:54:29
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Fri Oct 23 2026
 * Modified By: Masaki Morita
 */

`timescale 1ns / 1ps

module tb_GF24SquareScale;

reg  [3:0] gamma_i;
wire [3:0] square_scale_o;

integer result_file;

integer i;
integer fail_count;

reg [3:0] expected [0:15];

GF24SquareScale dut (
    .gamma_i (gamma_i),
    .square_scale_o (square_scale_o)
);

initial begin
    expected[4'h0] = 4'h0;
    expected[4'h1] = 4'hB;
    expected[4'h2] = 4'h6;
    expected[4'h3] = 4'hD;
    expected[4'h4] = 4'h8;
    expected[4'h5] = 4'h3;
    expected[4'h6] = 4'hE;
    expected[4'h7] = 4'h5;
    expected[4'h8] = 4'h4;
    expected[4'h9] = 4'hF;
    expected[4'hA] = 4'h2;
    expected[4'hB] = 4'h9;
    expected[4'hC] = 4'hC;
    expected[4'hD] = 4'h7;
    expected[4'hE] = 4'hA;
    expected[4'hF] = 4'h1;

    fail_count = 0;

    for (i = 0; i < 16; i = i + 1) begin
        gamma_i = i[3:0];
        #1;

        if (square_scale_o !== expected[i]) begin
            fail_count = fail_count + 1;

            $display(
                "[tb_GF24SquareScale] FAIL: input=%X expected=%X got=%X",
                gamma_i, expected[i], square_scale_o
                );
            result_file = $fopen("test_result.txt", "w");
            $fdisplay(result_file, "FAIL");
            $fclose(result_file); 
        end
    end

    if (fail_count == 0) begin
        $display("[tb_GF24SquareScale] PASS 16/16");
        result_file = $fopen("test_result.txt", "w");
        $fdisplay(result_file, "PASS");
        $fclose(result_file); 
    end
    else begin
        $display("[tb_GF24SquareScale] FAIL %0d/16 failed", fail_count);
    end

    $finish;
end

endmodule
