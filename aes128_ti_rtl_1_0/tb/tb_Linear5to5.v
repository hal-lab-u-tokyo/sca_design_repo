/*
 * File: tb_Linear5to5.v
 * Created Date: 2026-10-01 17:54:32
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Fri Oct 23 2026
 * Modified By: Masaki Morita
 */

`timescale 1ns / 1ps

module tb_Linear5to5;

integer result_file;

reg [4:0] x_i;
wire [4:0] a_o;

integer i;
integer j;
integer fail;
integer success;

Linear5to5 Linear5to5 (
    .x_i(x_i),
    .a_o(a_o)
);

initial begin

    fail = 0;
    success = 0;

    for(i=0;i<32;i=i+1) begin
        x_i = i;

        #1;

        if((^a_o) !== (^x_i)) begin
            fail = fail + 1;
            $display(
                "[tb_Linear5to5] FAIL x=%x a=%x",
                x_i, a_o
            );
        end else begin
            success = success + 1;
        end
    end

    if(fail==0) begin
        $display("[tb_Linear5to5] PASS %0d/32", success);
        
        result_file = $fopen("test_result.txt", "w");
        $fwrite(result_file, "PASS");
        $fclose(result_file);
    end
    else begin
        $display("[tb_Linear5to5] FAIL %0d cases", fail);  
        
        result_file = $fopen("test_result.txt", "w");
        $fwrite(result_file, "FAIL");
        $fclose(result_file);
    end
    $finish;
end

endmodule
