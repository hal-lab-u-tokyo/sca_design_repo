/*
 * File: tb_GF24Inverter.v
 * Created Date: 2026-10-01 17:54:04
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Thu Oct 01 2026
 * Modified By: Masaki Morita
 */

`timescale 1ns / 1ps

module tb_GF24Inverter;

reg  [3:0] a_i;

wire [3:0] inv_o;
wire [3:0] product;

integer i;
integer fail_count;

GF24Inverter dut_inv (
    .a_i   (a_i),
    .inv_o (inv_o)
);

GF24Multiplier dut_mul (
    .a_i (a_i),
    .b_i (inv_o),
    .p_o (product)
);

initial begin
    fail_count = 0;

    for (i = 0; i < 16; i = i + 1) begin
        a_i = i[3:0];
        #1;

        if (a_i == 4'h0) begin
            if (inv_o !== 4'h0) begin
                fail_count = fail_count + 1;

                $display(
                    "FAIL ZERO: inv(0) expected=0 got=%X",
                    inv_o
                );
            end
        end
        else begin
            if (product !== 4'hF) begin
                fail_count = fail_count + 1;

                $display(
                    "FAIL: x=%X inv=%X product=%X expected=F",
                    a_i,
                    inv_o,
                    product
                );
            end
        end
    end

    if (fail_count == 0)
        $display("GF24 INVERTER PASS: 16/16");
    else
        $display("GF24 INVERTER FAIL: %0d cases", fail_count);

    $finish;
end

endmodule
