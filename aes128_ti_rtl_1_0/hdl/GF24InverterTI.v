/*
 * File: GF24InverterTI.v
 * Created Date: 2026-10-22 16:07:11
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Thu Oct 22 2026
 * Modified By: Masaki Morita
 */

module GF24InverterTI (
    input  wire [4:0] X_i,
    input  wire [4:0] Y_i,
    input  wire [4:0] Z_i,
    input  wire [4:0] W_i,
    output wire [4:0] A_o,
    output wire [4:0] B_o,
    output wire [4:0] C_o,
    output wire [4:0] D_o
);

    // -------------------------------------------------------------------------
    // GF(2^4) Inverter
    //
    // (A, B, C, D) = (X, Y, Z, W)
    //
    // A= Z ⊕ W ⊕ XZ ⊕ YZ ⊕ YZW
    //
    // B= W ⊕ XZ ⊕ YZ ⊕ YW ⊕ XZW
    //
    // C= X ⊕ Y ⊕ XZ ⊕ XW ⊕ XYW
    //
    // D= Y ⊕ XZ ⊕ XW ⊕ YW ⊕ XYZ
    //
    // Each cubic, quadratic(product of and), and linear term is implemented using the uniform
    // five-input-share / five-output-share multiplication derived from Appendix B.2.6.
    // -------------------------------------------------------------------------

wire [4:0]   X,   Y,   Z,   W;
wire [4:0]  XZ,  YZ,  YW,  XW;
wire [4:0] YZW, XZW, XYW, XYZ;

// Linear terms
Linear5to5 Linear5to5_X (
    .x_i(X_i),
    .a_o(X)
);
Linear5to5 Linear5to5_Y (
    .x_i(Y_i),
    .a_o(Y)
);
Linear5to5 Linear5to5_Z (
    .x_i(Z_i),
    .a_o(Z)
);
Linear5to5 Linear5to5_W (
    .x_i(W_i),
    .a_o(W)
);

// Quadratic terms
Product5to5 Product5to5_XZ (
    .x_i(X_i),
    .y_i(Z_i),
    .a_o(XZ)
);
Product5to5 Product5to5_YZ (
    .x_i(Y_i),
    .y_i(Z_i),
    .a_o(YZ)
);
Product5to5 Product5to5_YW (
    .x_i(Y_i),
    .y_i(W_i),
    .a_o(YW)
);
Product5to5 Product5to5_XW (
    .x_i(X_i),
    .y_i(W_i),
    .a_o(XW)
);

// Cubic terms
Cubic5to5 Cubic5to5_YZW (
    .x_i(Y_i),
    .y_i(Z_i),
    .z_i(W_i),
    .a_o(YZW)
);
Cubic5to5 Cubic5to5_XZW (
    .x_i(X_i),
    .y_i(Z_i),
    .z_i(W_i),
    .a_o(XZW)
);
Cubic5to5 Cubic5to5_XYW (
    .x_i(X_i),
    .y_i(Y_i),
    .z_i(W_i),
    .a_o(XYW)
);
Cubic5to5 Cubic5to5_XYZ (
    .x_i(X_i),
    .y_i(Y_i),
    .z_i(Z_i),
    .a_o(XYZ)
);

assign A_o = Z ^ W ^ XZ ^ YZ ^ YZW;
assign B_o = W ^ XZ ^ YZ ^ YW ^ XZW;
assign C_o = X ^ Y ^ XZ ^ XW ^ XYW;
assign D_o = Y ^ XZ ^ XW ^ YW ^ XYZ;

endmodule
