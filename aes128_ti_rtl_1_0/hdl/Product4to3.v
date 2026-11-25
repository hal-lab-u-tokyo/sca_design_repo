/*
 * File: Product4to3.v
 * Created Date: 2026-10-22 16:08:27
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Thu Oct 22 2026
 * Modified By: Masaki Morita
 */

module Product4to3 (
    input  wire [3:0] x_i,
    input wire [3:0] y_i,
    output wire [2:0] a_o
);

assign a_o[0] = (x_i[1] ^ x_i[2] ^ x_i[3]) & (y_i[1] ^ y_i[2]) ^ y_i[3];
assign a_o[1] = ((x_i[0] ^ x_i[2]) & (y_i[0] ^ y_i[3])) ^ (x_i[0] & y_i[2]) ^ x_i[3];
assign a_o[2] = ((x_i[1] ^ x_i[3]) & (y_i[0] ^ y_i[3])) ^ (x_i[0] & y_i[1]) ^ x_i[3] ^ y_i[3];

endmodule
