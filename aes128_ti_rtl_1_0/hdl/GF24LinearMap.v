/*
 * File: GF24LinearMap.v
 * Created Date: 2026-10-22 16:07:18
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Thu Oct 22 2026
 * Modified By: Masaki Morita
 */

module GF24LinearMap(
    input wire [7:0] aes_i,
    output wire [3:0] gamma1_o,
    output wire [3:0] gamma0_o
);

// Base on the result of linear_mapping_canright.py
assign gamma1_o[3] = aes_i[7] ^ aes_i[6] ^ aes_i[5] ^ aes_i[2] ^ aes_i[1] ^ aes_i[0];
assign gamma1_o[2] = aes_i[6] ^ aes_i[5] ^ aes_i[4] ^ aes_i[0];
assign gamma1_o[1] = aes_i[6] ^ aes_i[5] ^ aes_i[1] ^ aes_i[0];
assign gamma1_o[0] = aes_i[7] ^ aes_i[6] ^ aes_i[5] ^ aes_i[0];
assign gamma0_o[3] = aes_i[7] ^ aes_i[4] ^ aes_i[3] ^ aes_i[1] ^ aes_i[0];
assign gamma0_o[2] = aes_i[0];
assign gamma0_o[1] = aes_i[6] ^ aes_i[5] ^ aes_i[0];
assign gamma0_o[0] = aes_i[6] ^ aes_i[3] ^ aes_i[2] ^ aes_i[1] ^ aes_i[0];

endmodule
