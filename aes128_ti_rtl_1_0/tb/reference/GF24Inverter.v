`timescale 1ns / 1ps

module GF24Inverter (
    input  wire [3:0] a_i,
    output wire [3:0] inv_o
);

wire X;
wire Y;
wire Z;
wire W;

assign X = a_i[3];
assign Y = a_i[2];
assign Z = a_i[1];
assign W = a_i[0];

// (A, B, C, D) = Inv(X, Y, Z, W)
//
// X, A: MSB
// W, D: LSB

assign inv_o[3] =
      Z
    ^ W
    ^ (X & Z)
    ^ (Y & Z)
    ^ (Y & Z & W);

assign inv_o[2] =
      W
    ^ (X & Z)
    ^ (Y & Z)
    ^ (Y & W)
    ^ (X & Z & W);

assign inv_o[1] =
      X
    ^ Y
    ^ (X & Z)
    ^ (X & W)
    ^ (X & Y & W);

assign inv_o[0] =
      Y
    ^ (X & Z)
    ^ (X & W)
    ^ (Y & W)
    ^ (X & Y & Z);

endmodule
