/*
 * File: Mixcolumns.v
 * Created Date: 2026-10-15 18:25:37
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Thu Oct 15 2026
 * Modified By: Masaki Morita
 */

module Mixcolumns(
    // Input from StateArray
    input  wire [63:0]  mc_in,

    // Output to StateArray
    output wire [63:0]  mc_out
);

wire [7:0] a0_1 = mc_in[63:56];
wire [7:0] a0_2 = mc_in[55:48];

wire [7:0] a1_1 = mc_in[47:40];
wire [7:0] a1_2 = mc_in[39:32];

wire [7:0] a2_1 = mc_in[31:24];
wire [7:0] a2_2 = mc_in[23:16];

wire [7:0] a3_1 = mc_in[15:8];
wire [7:0] a3_2 = mc_in[7:0];


function [7:0] xtime;
    input [7:0] a;
    begin
        xtime = {a[6:0], 1'b0}
              ^ (a[7] ? 8'h1b : 8'h00);
    end
endfunction


// Share 1
wire [7:0] b0_1, b1_1, b2_1, b3_1;

assign b0_1 = xtime(a0_1)
            ^ (xtime(a1_1) ^ a1_1)
            ^ a2_1
            ^ a3_1;

assign b1_1 = a0_1
            ^ xtime(a1_1)
            ^ (xtime(a2_1) ^ a2_1)
            ^ a3_1;

assign b2_1 = a0_1
            ^ a1_1
            ^ xtime(a2_1)
            ^ (xtime(a3_1) ^ a3_1);

assign b3_1 = (xtime(a0_1) ^ a0_1)
            ^ a1_1
            ^ a2_1
            ^ xtime(a3_1);


// Share 2
wire [7:0] b0_2, b1_2, b2_2, b3_2;

assign b0_2 = xtime(a0_2)
            ^ (xtime(a1_2) ^ a1_2)
            ^ a2_2
            ^ a3_2;

assign b1_2 = a0_2
            ^ xtime(a1_2)
            ^ (xtime(a2_2) ^ a2_2)
            ^ a3_2;

assign b2_2 = a0_2
            ^ a1_2
            ^ xtime(a2_2)
            ^ (xtime(a3_2) ^ a3_2);

assign b3_2 = (xtime(a0_2) ^ a0_2)
            ^ a1_2
            ^ a2_2
            ^ xtime(a3_2);

assign mc_out = {
    b0_1, b0_2,
    b1_1, b1_2,
    b2_1, b2_2,
    b3_1, b3_2
};

endmodule