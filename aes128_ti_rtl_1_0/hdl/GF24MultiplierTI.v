/*
 * File: GF24MultiplierTI.v
 * Created Date: 2026-10-22 16:07:53
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Thu Oct 22 2026
 * Modified By: Masaki Morita
 */

module GF24MultiplierTI (

    // Four shares of each coordinate bit in (X, Y, Z, W)
    input  wire [3:0] X_i,
    input  wire [3:0] Y_i,
    input  wire [3:0] Z_i,
    input  wire [3:0] W_i,

    // Four shares of each coordinate bit in (K, L, M, N)
    input  wire [3:0] K_i,
    input  wire [3:0] L_i,
    input  wire [3:0] M_i,
    input  wire [3:0] N_i,

    // Three output shares of each coordinate bit in (A, B, C, D)
    output wire [2:0] A_o,
    output wire [2:0] B_o,
    output wire [2:0] C_o,
    output wire [2:0] D_o
);

    // -------------------------------------------------------------------------
    // GF(2^4) Multiplier
    //
    // (A, B, C, D) = (X, Y, Z, W) × (K, L, M, N)
    //
    // A = XK ⊕ ZK ⊕ WK ⊕ YL ⊕ ZL
    //   ⊕ XM ⊕ YM ⊕ ZM ⊕ WM
    //   ⊕ XN ⊕ ZN
    //
    // B = YK ⊕ ZK
    //   ⊕ XL ⊕ YL ⊕ WL
    //   ⊕ XM ⊕ ZM
    //   ⊕ YN ⊕ WN
    //
    // C = XK ⊕ YK ⊕ ZK ⊕ WK
    //   ⊕ XL ⊕ ZL
    //   ⊕ XM ⊕ YM ⊕ ZM
    //   ⊕ XN ⊕ WN
    //
    // D = XK ⊕ ZK
    //   ⊕ YL ⊕ WL
    //   ⊕ XM ⊕ WM
    //   ⊕ YN ⊕ ZN ⊕ WN
    //
    // Each quadratic term is implemented using the uniform
    // four-input-share / three-output-share multiplication
    // given in Appendix B.2.3.
    // -------------------------------------------------------------------------

    wire [2:0] XK, YK, ZK, WK;
    wire [2:0] XL, YL, ZL, WL;
    wire [2:0] XM, YM, ZM, WM;
    wire [2:0] XN, YN, ZN, WN;

    // Products with K
    Product4to3 Product4to3_XK (
        .x_i(X_i),
        .y_i(K_i),
        .a_o(XK)
    );

    Product4to3 Product4to3_YK (
        .x_i(Y_i),
        .y_i(K_i),
        .a_o(YK)
    );

    Product4to3 Product4to3_ZK (
        .x_i(Z_i),
        .y_i(K_i),
        .a_o(ZK)
    );

    Product4to3 Product4to3_WK (
        .x_i(W_i),
        .y_i(K_i),
        .a_o(WK)
    );

    // Products with L
    Product4to3 Product4to3_XL (
        .x_i(X_i),
        .y_i(L_i),
        .a_o(XL)
    );

    Product4to3 Product4to3_YL (
        .x_i(Y_i),
        .y_i(L_i),
        .a_o(YL)
    );

    Product4to3 Product4to3_ZL (
        .x_i(Z_i),
        .y_i(L_i),
        .a_o(ZL)
    );

    Product4to3 Product4to3_WL (
        .x_i(W_i),
        .y_i(L_i),
        .a_o(WL)
    );

    // Products with M
    Product4to3 Product4to3_XM (
        .x_i(X_i),
        .y_i(M_i),
        .a_o(XM)
    );

    Product4to3 Product4to3_YM (
        .x_i(Y_i),
        .y_i(M_i),
        .a_o(YM)
    );

    Product4to3 Product4to3_ZM (
        .x_i(Z_i),
        .y_i(M_i),
        .a_o(ZM)
    );

    Product4to3 Product4to3_WM (
        .x_i(W_i),
        .y_i(M_i),
        .a_o(WM)
    );

    // Products with N
    Product4to3 Product4to3_XN (
        .x_i(X_i),
        .y_i(N_i),
        .a_o(XN)
    );

    Product4to3 Product4to3_YN (
        .x_i(Y_i),
        .y_i(N_i),
        .a_o(YN)
    );

    Product4to3 Product4to3_ZN (
        .x_i(Z_i),
        .y_i(N_i),
        .a_o(ZN)
    );

    Product4to3 Product4to3_WN (
        .x_i(W_i),
        .y_i(N_i),
        .a_o(WN)
    );

    assign A_o = XK ^ ZK ^ WK ^ YL ^ ZL ^
                 XM ^ YM ^ ZM ^ WM ^ XN ^ ZN;

    assign B_o = YK ^ ZK ^ XL ^ YL ^ WL ^
                 XM ^ ZM ^ YN ^ WN;

    assign C_o = XK ^ YK ^ ZK ^ WK ^ XL ^ ZL ^
                 XM ^ YM ^ ZM ^ XN ^ WN;

    assign D_o = XK ^ ZK ^ YL ^ WL ^
                 XM ^ WM ^ YN ^ ZN ^ WN;

endmodule
