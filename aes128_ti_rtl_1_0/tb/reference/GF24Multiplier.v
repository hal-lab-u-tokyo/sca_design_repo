/*
 * File: GF24Multiplier.v
 * Created Date: 2026-10-22 16:07:48
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Thu Oct 22 2026
 * Modified By: Masaki Morita
 */

module GF24Multiplier (
    input  wire [3:0] a_i,
    input  wire [3:0] b_i,
    output wire [3:0] p_o
);

wire X;
wire Y;
wire Z;
wire W;

wire K;
wire L;
wire M;
wire N;

assign X = a_i[3];
assign Y = a_i[2];
assign Z = a_i[1];
assign W = a_i[0];

assign K = b_i[3];
assign L = b_i[2];
assign M = b_i[1];
assign N = b_i[0];

// (A, B, C, D) = (X, Y, Z, W) * (K, L, M, N)
//
// X, K, A: MSB
// W, N, D: LSB

assign p_o[3] =
      (X & K)
    ^ (Z & K)
    ^ (W & K)
    ^ (Y & L)
    ^ (Z & L)
    ^ (X & M)
    ^ (Y & M)
    ^ (Z & M)
    ^ (W & M)
    ^ (X & N)
    ^ (Z & N);

assign p_o[2] =
      (Y & K)
    ^ (Z & K)
    ^ (X & L)
    ^ (Y & L)
    ^ (W & L)
    ^ (X & M)
    ^ (Z & M)
    ^ (Y & N)
    ^ (W & N);

assign p_o[1] =
      (X & K)
    ^ (Y & K)
    ^ (Z & K)
    ^ (W & K)
    ^ (X & L)
    ^ (Z & L)
    ^ (X & M)
    ^ (Y & M)
    ^ (Z & M)
    ^ (X & N)
    ^ (W & N);

assign p_o[0] =
      (X & K)
    ^ (Z & K)
    ^ (Y & L)
    ^ (W & L)
    ^ (X & M)
    ^ (W & M)
    ^ (Y & N)
    ^ (Z & N)
    ^ (W & N);

endmodule
