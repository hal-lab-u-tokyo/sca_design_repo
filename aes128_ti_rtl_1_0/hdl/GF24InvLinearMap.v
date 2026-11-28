/*
 * File: GF24InvLinearMap.v
 * Created Date: 2026-10-22 16:07:15
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Thu Oct 22 2026
 * Modified By: Masaki Morita
 */

module GF24InvLinearMap(
    input  wire [3:0] gamma1_i,
    input  wire [3:0] gamma0_i,
    output wire [7:0] aes_o
);

// Base on the result of linear_mapping_canright.py
//
// NOTE:
// AES affine constant 8'h63 is NOT included here.

assign aes_o[7] = gamma1_i[1] ^ gamma0_i[3];
assign aes_o[6] = gamma1_i[3] ^ gamma0_i[3];
assign aes_o[5] = gamma1_i[2] ^ gamma0_i[0];
assign aes_o[4] = gamma1_i[3] ^ gamma1_i[1] ^ gamma0_i[3];
assign aes_o[3] = gamma1_i[3] ^ gamma1_i[2] ^ gamma1_i[1] ^ gamma1_i[0] ^ gamma0_i[3];
assign aes_o[2] = gamma1_i[2] ^ gamma1_i[1] ^ gamma0_i[3] ^ gamma0_i[2] ^ gamma0_i[0];
assign aes_o[1] = gamma1_i[1] ^ gamma1_i[0] ^ gamma0_i[1];
assign aes_o[0] = gamma1_i[2] ^ gamma1_i[0] ^ gamma0_i[1];

endmodule