/*
 * File: Linear5to5.v
 * Created Date: 2026-10-22 16:08:18
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Thu Oct 22 2026
 * Modified By: Masaki Morita
 */

module Linear5to5 (
    input  wire [4:0] x_i,
    output wire [4:0] a_o
);

assign a_o[0] = x_i[1];
assign a_o[1] = x_i[2];
assign a_o[2] = x_i[3];
assign a_o[3] = x_i[4];
assign a_o[4] = x_i[0];

endmodule
