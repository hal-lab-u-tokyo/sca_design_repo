/*
 * File: GF24SquareScale.v
 * Created Date: 2026-10-22 16:08:03
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Thu Oct 22 2026
 * Modified By: Masaki Morita
 */

module GF24SquareScale (
    input  wire [3:0] gamma_i,
    output wire [3:0] square_scale_o
);

wire X;
wire Y;
wire Z;
wire W;


assign X = gamma_i[3];
assign Y = gamma_i[2];
assign Z = gamma_i[1];
assign W = gamma_i[0];

// SquareScale(gamma) = nu * gamma^2
//
// nu = 0xEC in the AES polynomial basis
//    = 4'b0001 in Bilgin's GF(2^4) normal-basis representation
//
// Derived from the Bilgin GF(2^4) multiplier:
// 1000 -> 0100
// 0100 -> 1000
// 0010 -> 0110
// 0001 -> 1011

assign square_scale_o[3] = Y ^ W;
assign square_scale_o[2] = X ^ Z;
assign square_scale_o[1] = Z ^ W;
assign square_scale_o[0] = W;

endmodule
