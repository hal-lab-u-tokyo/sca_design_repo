/*
 * File: tb_Product4to3.v
 * Created Date: 2026-10-01 17:54:39
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Wed Nov 25 2026
 * Modified By: Masaki Morita
 */

`timescale 1ns / 1ps

module tb_Product4to3;

reg [3:0] x_i;
reg [3:0] y_i;
wire [2:0] a_o;

integer result_file;

integer i;
integer j;
integer fail;
integer success;

Product4to3 u_and (
    .x_i(x_i),
    .y_i(y_i),
    .a_o(a_o)
);

initial begin

    fail = 0;
    success = 0;

    for(i=0;i<16;i=i+1) begin
    x_i = i;
        for(j=0;j<16;j=j+1) begin
        y_i = j;
        #1;
            if ((^a_o) !== ((^x_i) & (^y_i))) begin
                fail = fail + 1;

                $display(
                    "[tb_Product4to3] FAIL x=%x y=%x a=%x",
                    x_i, y_i, a_o
                    );
            end else begin
                success = success + 1;
            end

        end
    end

    if(fail==0) begin
        $display("[tb_Product4to3] PASS %0d/256", success);
        
        result_file = $fopen("test_result.txt", "w");
        $fwrite(result_file, "PASS");
        $fclose(result_file);
    end
    else begin
        $display("[tb_Product4to3] FAIL %0d cases", fail);
        
        result_file = $fopen("test_result.txt", "w");
        $fwrite(result_file, "FAIL");
        $fclose(result_file);
    end

    $finish;
end

endmodule
