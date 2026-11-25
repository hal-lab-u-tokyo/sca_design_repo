/*
 * File: Cubic5to5.v
 * Created Date: 2026-10-22 16:06:59
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Thu Oct 22 2026
 * Modified By: Masaki Morita
 */

module Cubic5to5 (
    input  wire [4:0] x_i,
    input  wire [4:0] y_i,
    input  wire [4:0] z_i,
    output wire [4:0] a_o
);

assign a_o[0] = (x_i[1] ^ x_i[2] ^ x_i[3] ^ x_i[4])
                & (y_i[1] ^ y_i[2] ^ y_i[3] ^ y_i[4])
                & (z_i[1] ^ z_i[2] ^ z_i[3] ^ z_i[4]);
assign a_o[1] = (x_i[0] & (y_i[2] ^ y_i[3] ^ y_i[4]) & (z_i[2] ^ z_i[3] ^ z_i[4]))
                ^ (y_i[0] & (x_i[2] ^ x_i[3] ^ x_i[4]) & (z_i[2] ^ z_i[3] ^ z_i[4]))
                ^ (z_i[0] & (x_i[2] ^ x_i[3] ^ x_i[4]) & (y_i[2] ^ y_i[3] ^ y_i[4]))
                ^ (x_i[0] & y_i[0] & (z_i[2] ^ z_i[3] ^ z_i[4]))
                ^ (x_i[0] & z_i[0] & (y_i[2] ^ y_i[3] ^ y_i[4]))
                ^ (y_i[0] & z_i[0] & (x_i[2] ^ x_i[3] ^ x_i[4]))
                ^ (x_i[0] & y_i[0] & z_i[0]);
assign a_o[2] = (x_i[0] & y_i[0] & z_i[1]) ^ (x_i[0] & y_i[1] & z_i[0]) ^ (x_i[1] & y_i[0] & z_i[0])
                ^ (x_i[0] & y_i[1] & z_i[1]) ^ (x_i[1] & y_i[0] & z_i[1]) ^ (x_i[1] & y_i[1] & z_i[0])
                ^ (x_i[0] & y_i[1] & z_i[3]) ^ (x_i[1] & y_i[0] & z_i[3]) ^ (x_i[0] & y_i[3] & z_i[1])
                ^ (x_i[1] & y_i[3] & z_i[0]) ^ (x_i[3] & y_i[0] & z_i[1]) ^ (x_i[3] & y_i[1] & z_i[0])
                ^ (x_i[0] & y_i[1] & z_i[4]) ^ (x_i[1] & y_i[0] & z_i[4]) ^ (x_i[0] & y_i[4] & z_i[1])
                ^ (x_i[1] & y_i[4] & z_i[0]) ^ (x_i[4] & y_i[0] & z_i[1]) ^ (x_i[4] & y_i[1] & z_i[0]);
assign a_o[3] = (x_i[0] & y_i[1] & z_i[2]) ^ (x_i[0] & y_i[2] & z_i[1]) ^ (x_i[1] & y_i[0] & z_i[2])
                ^ (x_i[1] & y_i[2] & z_i[0]) ^ (x_i[2] & y_i[0] & z_i[1]) ^ (x_i[2] & y_i[1] & z_i[0]);
assign a_o[4] = 1'b0;

endmodule
