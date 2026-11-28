/*
 * File: SBox_TI.v
 * Created Date: 2026-10-01 17:56:18
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Tue Oct 06 2026
 * Modified By: Masaki Morita
 */

module SBox_TI (
    input  wire       clk,

    input  wire [7:0] in1,
    input  wire [7:0] in2,
    input  wire [7:0] in3,
    input  wire [7:0] in4,

    input wire  [3:0] r1,
    input wire  [3:0] r2,
    input wire  [3:0] r3,
    input wire  [3:0] r4,
    input wire  [3:0] r5,

    output wire [7:0] out1,
    output wire [7:0] out2,
    output wire [7:0] out3
);

    // Linear mapping
    wire [3:0] upper1, upper2, upper3, upper4;
    wire [3:0] lower1, lower2, lower3, lower4;

    GF24LinearMap lm_share1 (
        .aes_i    (in1),
        .gamma1_o (upper1),
        .gamma0_o (lower1)
    );

    GF24LinearMap lm_share2 (
        .aes_i    (in2),
        .gamma1_o (upper2),
        .gamma0_o (lower2)
    );

    GF24LinearMap lm_share3 (
        .aes_i    (in3),
        .gamma1_o (upper3),
        .gamma0_o (lower3)
    );

    GF24LinearMap lm_share4 (
        .aes_i    (in4),
        .gamma1_o (upper4),
        .gamma0_o (lower4)
    );


    // ----------
    // 　Phase 1
    // ----------
    // 4 shares -> 2 shares for SquareScale
    wire [3:0] phase1_sqsc_in1;
    wire [3:0] phase1_sqsc_in2;

    wire [3:0] phase1_sqsc_out1;
    wire [3:0] phase1_sqsc_out2;

    assign phase1_sqsc_in1 = upper1 ^ upper2 ^ lower1 ^ lower2;
    assign phase1_sqsc_in2 = upper3 ^ upper4 ^ lower3 ^ lower4;

    GF24SquareScale phase1_sqsc_share1 (
        .gamma_i        (phase1_sqsc_in1),
        .square_scale_o (phase1_sqsc_out1)
    );

    GF24SquareScale phase1_sqsc_share2 (
        .gamma_i        (phase1_sqsc_in2),
        .square_scale_o (phase1_sqsc_out2)
    );

    // GF(2^4) multiplication: upper * lower    // GF(2^4) multiplication: upper * lower
    //
    // upper1..4 / lower1..4 are represented share-wise:
    //   upper1 = {X1, Y1, Z1, W1}
    //   upper2 = {X2, Y2, Z2, W2}
    //   ...
    //
    // GF24MultiplierTI expects coordinate-wise share vectors:
    //   X_i = {X4, X3, X2, X1}
    //   Y_i = {Y4, Y3, Y2, Y1}
    //   ...

    wire [3:0] phase1_mul_X;
    wire [3:0] phase1_mul_Y;
    wire [3:0] phase1_mul_Z;
    wire [3:0] phase1_mul_W;

    wire [3:0] phase1_mul_K;
    wire [3:0] phase1_mul_L;
    wire [3:0] phase1_mul_M;
    wire [3:0] phase1_mul_N;

    // Transpose: 4-bit x 4 shares -> 4-bit share vector x 4 coordinates
    assign phase1_mul_X = {
        upper4[3], upper3[3], upper2[3], upper1[3]
    };

    assign phase1_mul_Y = {
        upper4[2], upper3[2], upper2[2], upper1[2]
    };

    assign phase1_mul_Z = {
        upper4[1], upper3[1], upper2[1], upper1[1]
    };

    assign phase1_mul_W = {
        upper4[0], upper3[0], upper2[0], upper1[0]
    };

    assign phase1_mul_K = {
        lower4[3], lower3[3], lower2[3], lower1[3]
    };

    assign phase1_mul_L = {
        lower4[2], lower3[2], lower2[2], lower1[2]
    };

    assign phase1_mul_M = {
        lower4[1], lower3[1], lower2[1], lower1[1]
    };

    assign phase1_mul_N = {
        lower4[0], lower3[0], lower2[0], lower1[0]
    };


    wire [2:0] phase1_mul_A;
    wire [2:0] phase1_mul_B;
    wire [2:0] phase1_mul_C;
    wire [2:0] phase1_mul_D;

    GF24MultiplierTI phase1_multiplier (
        .X_i (phase1_mul_X),
        .Y_i (phase1_mul_Y),
        .Z_i (phase1_mul_Z),
        .W_i (phase1_mul_W),

        .K_i (phase1_mul_K),
        .L_i (phase1_mul_L),
        .M_i (phase1_mul_M),
        .N_i (phase1_mul_N),

        .A_o (phase1_mul_A),
        .B_o (phase1_mul_B),
        .C_o (phase1_mul_C),
        .D_o (phase1_mul_D)
    );

    // Transpose back:
    // 3 shares of each coordinate -> three 4-bit GF(2^4) shares
    wire [3:0] phase1_mul_share1;
    wire [3:0] phase1_mul_share2;
    wire [3:0] phase1_mul_share3;

    assign phase1_mul_share1 = {
        phase1_mul_A[0],
        phase1_mul_B[0],
        phase1_mul_C[0],
        phase1_mul_D[0]
    };

    assign phase1_mul_share2 = {
        phase1_mul_A[1],
        phase1_mul_B[1],
        phase1_mul_C[1],
        phase1_mul_D[1]
    };

    assign phase1_mul_share3 = {
        phase1_mul_A[2],
        phase1_mul_B[2],
        phase1_mul_C[2],
        phase1_mul_D[2]
    };

    // phase1 remasking
    wire [3:0] phase1_sqsc_remask1;
    wire [3:0] phase1_sqsc_remask2;
    wire [3:0] phase1_correction_mask;

    assign phase1_sqsc_remask1 = phase1_sqsc_out1 ^ r1;
    assign phase1_sqsc_remask2 = phase1_sqsc_out2 ^ r2;
    assign phase1_correction_mask = r1 ^ r2;

    // pipeline register
    // P1 = 56 bits
    //   upper shares        : 4 bit x 4 = 16 bit
    //   lower shares        : 4 bit x 4 = 16 bit
    //   multiplier shares   : 4 bit x 3 = 12 bit
    //   sqsc shares         : 4 bit x 2 =  8 bit
    //   correction mask     : 4 bit     =  4 bit
    //                                  --------
    //                                    56 bit

    reg [55:0] P1;

    always @(posedge clk) begin
        P1 <= {
            upper1,
            upper2,
            upper3,
            upper4,

            lower1,
            lower2,
            lower3,
            lower4,

            phase1_mul_share1,
            phase1_mul_share2,
            phase1_mul_share3,

            phase1_sqsc_remask1,
            phase1_sqsc_remask2,

            phase1_correction_mask
        };
    end

    // --------------------
    // P1 signal mapping
    // --------------------

    wire [3:0] p1_upper1;
    wire [3:0] p1_upper2;
    wire [3:0] p1_upper3;
    wire [3:0] p1_upper4;

    wire [3:0] p1_lower1;
    wire [3:0] p1_lower2;
    wire [3:0] p1_lower3;
    wire [3:0] p1_lower4;

    wire [3:0] p1_mul_share1;
    wire [3:0] p1_mul_share2;
    wire [3:0] p1_mul_share3;

    wire [3:0] p1_sqsc_share1;
    wire [3:0] p1_sqsc_share2;

    wire [3:0] p1_correction_mask;

    assign {
        p1_upper1,
        p1_upper2,
        p1_upper3,
        p1_upper4,

        p1_lower1,
        p1_lower2,
        p1_lower3,
        p1_lower4,

        p1_mul_share1,
        p1_mul_share2,
        p1_mul_share3,

        p1_sqsc_share1,
        p1_sqsc_share2,

        p1_correction_mask
    } = P1;

    // -----------
    //   Phase 2
    // -----------

    // Complete re-masking and construct 5 input shares
    wire [3:0] phase2_inv_in1;
    wire [3:0] phase2_inv_in2;
    wire [3:0] phase2_inv_in3;
    wire [3:0] phase2_inv_in4;
    wire [3:0] phase2_inv_in5;

    assign phase2_inv_in1 = p1_sqsc_share1;
    assign phase2_inv_in2 = p1_sqsc_share2;
    assign phase2_inv_in3 = p1_mul_share1 ^ p1_correction_mask;
    assign phase2_inv_in4 = p1_mul_share2;
    assign phase2_inv_in5 = p1_mul_share3;


    // Transpose: 4-bit x 5 shares -> 5-bit x 4 coordinates
    wire [4:0] phase2_inv_X;
    wire [4:0] phase2_inv_Y;
    wire [4:0] phase2_inv_Z;
    wire [4:0] phase2_inv_W;

    assign phase2_inv_X = {
        phase2_inv_in5[3], phase2_inv_in4[3], phase2_inv_in3[3], phase2_inv_in2[3], phase2_inv_in1[3]
    };

    assign phase2_inv_Y = {
        phase2_inv_in5[2], phase2_inv_in4[2], phase2_inv_in3[2], phase2_inv_in2[2], phase2_inv_in1[2]
    };

    assign phase2_inv_Z = {
        phase2_inv_in5[1], phase2_inv_in4[1], phase2_inv_in3[1], phase2_inv_in2[1], phase2_inv_in1[1]
    };

    assign phase2_inv_W = {
        phase2_inv_in5[0], phase2_inv_in4[0], phase2_inv_in3[0], phase2_inv_in2[0], phase2_inv_in1[0]
    };


    // GF(2^4) inversion
    wire [4:0] phase2_inv_A;
    wire [4:0] phase2_inv_B;
    wire [4:0] phase2_inv_C;
    wire [4:0] phase2_inv_D;

    GF24InverterTI inverter (
        .X_i (phase2_inv_X),
        .Y_i (phase2_inv_Y),
        .Z_i (phase2_inv_Z),
        .W_i (phase2_inv_W),

        .A_o (phase2_inv_A),
        .B_o (phase2_inv_B),
        .C_o (phase2_inv_C),
        .D_o (phase2_inv_D)
    );

    // Retranspose: 5-bit x 4 coordinates -> 4-bit x 5 shares
    wire [3:0] phase2_inv_out1;
    wire [3:0] phase2_inv_out2;
    wire [3:0] phase2_inv_out3;
    wire [3:0] phase2_inv_out4;
    wire [3:0] phase2_inv_out5;

    assign phase2_inv_out1 = {
        phase2_inv_A[0], phase2_inv_B[0],
        phase2_inv_C[0], phase2_inv_D[0]
    };

    assign phase2_inv_out2 = {
        phase2_inv_A[1], phase2_inv_B[1],
        phase2_inv_C[1], phase2_inv_D[1]
    };

    assign phase2_inv_out3 = {
        phase2_inv_A[2], phase2_inv_B[2],
        phase2_inv_C[2], phase2_inv_D[2]
    };

    assign phase2_inv_out4 = {
        phase2_inv_A[3], phase2_inv_B[3],
        phase2_inv_C[3], phase2_inv_D[3]
    };

    assign phase2_inv_out5 = {
        phase2_inv_A[4], phase2_inv_B[4],
        phase2_inv_C[4], phase2_inv_D[4]
    };


    // Masking after inverter
    wire [3:0] phase2_inv_mask1;
    wire [3:0] phase2_inv_mask2;
    wire [3:0] phase2_inv_mask3;
    wire [3:0] phase2_inv_mask4;
    wire [3:0] phase2_inv_mask5;

    assign phase2_inv_mask4 = phase2_inv_out1;
    assign phase2_inv_mask1 = phase2_inv_out2 ^ r3;
    assign phase2_inv_mask2 = phase2_inv_out3 ^ r4;
    assign phase2_inv_mask3 = phase2_inv_out4 ^ r5;
    assign phase2_inv_mask5 = phase2_inv_out5;


    wire [3:0] phase2_inv_correction_mask;
    assign phase2_inv_correction_mask = r3 ^ r4 ^ r5;
    
    // pipeline register
    // P2 = 56 bits
    //   upper shares        : 4 bit x 4 = 16 bit
    //   lower shares        : 4 bit x 4 = 16 bit
    //   inverter shares     : 4 bit x 5 = 20 bit
    //   correction mask     : 4 bit     =  4 bit
    //                                  --------
    //                                    56 bit
    reg [55:0] P2;
    always @(posedge clk) begin
        P2 <= {
            p1_upper1,
            p1_upper2,
            p1_upper3,
            p1_upper4,

            p1_lower1,
            p1_lower2,
            p1_lower3,
            p1_lower4,

            phase2_inv_mask1,
            phase2_inv_mask2,
            phase2_inv_mask3,
            phase2_inv_mask4,
            phase2_inv_mask5,

            phase2_inv_correction_mask
        };
    end

    // ----------
    // 　Phase 3
    // ----------

    // P2 signal mapping
    wire [3:0] p3_upper1;
    wire [3:0] p3_upper2;
    wire [3:0] p3_upper3;
    wire [3:0] p3_upper4;

    wire [3:0] p3_lower1;
    wire [3:0] p3_lower2;
    wire [3:0] p3_lower3;
    wire [3:0] p3_lower4;

    wire [3:0] p3_inv_remask1;
    wire [3:0] p3_inv_remask2;
    wire [3:0] p3_inv_remask3;
    wire [3:0] p3_inv_remask4;
    wire [3:0] p3_inv_remask5;

    wire [3:0] p3_correction_mask;

    assign {
        p3_upper1,
        p3_upper2,
        p3_upper3,
        p3_upper4,

        p3_lower1,
        p3_lower2,
        p3_lower3,
        p3_lower4,

        p3_inv_remask1,
        p3_inv_remask2,
        p3_inv_remask3,
        p3_inv_remask4,
        p3_inv_remask5,

        p3_correction_mask
    } = P2;


    // -------------------------------------------------------------------------
    // Reduce inverter output from 5 shares to 4 shares
    // -------------------------------------------------------------------------

    wire [3:0] p3_inv_mask1;
    wire [3:0] p3_inv_mask2;
    wire [3:0] p3_inv_mask3;
    wire [3:0] p3_inv_mask4;

    assign p3_inv_mask1 = p3_inv_remask1 ^ p3_inv_remask2;
    assign p3_inv_mask2 = p3_inv_remask3;
    assign p3_inv_mask3 = p3_inv_remask4;
    assign p3_inv_mask4 = p3_inv_remask5 ^ p3_correction_mask;


    // -------------------------------------------------------------------------
    // Transpose share-wise representation to coordinate-wise representation
    //
    // p3_upper1 = {X1, Y1, Z1, W1}
    // p3_upper2 = {X2, Y2, Z2, W2}
    // ...
    //
    // GF24MultiplierTI expects:
    //   X_i = {X4, X3, X2, X1}
    //   Y_i = {Y4, Y3, Y2, Y1}
    //   Z_i = {Z4, Z3, Z2, Z1}
    //   W_i = {W4, W3, W2, W1}
    // -------------------------------------------------------------------------

    // upper = gamma1
    wire [3:0] phase3_upper_X;
    wire [3:0] phase3_upper_Y;
    wire [3:0] phase3_upper_Z;
    wire [3:0] phase3_upper_W;

    assign phase3_upper_X = {
        p3_upper4[3], p3_upper3[3], p3_upper2[3], p3_upper1[3]
    };

    assign phase3_upper_Y = {
        p3_upper4[2], p3_upper3[2], p3_upper2[2], p3_upper1[2]
    };

    assign phase3_upper_Z = {
        p3_upper4[1], p3_upper3[1], p3_upper2[1], p3_upper1[1]
    };

    assign phase3_upper_W = {
        p3_upper4[0], p3_upper3[0], p3_upper2[0], p3_upper1[0]
    };


    // lower = gamma0
    wire [3:0] phase3_lower_X;
    wire [3:0] phase3_lower_Y;
    wire [3:0] phase3_lower_Z;
    wire [3:0] phase3_lower_W;

    assign phase3_lower_X = {
        p3_lower4[3], p3_lower3[3], p3_lower2[3], p3_lower1[3]
    };

    assign phase3_lower_Y = {
        p3_lower4[2], p3_lower3[2], p3_lower2[2], p3_lower1[2]
    };

    assign phase3_lower_Z = {
        p3_lower4[1], p3_lower3[1], p3_lower2[1], p3_lower1[1]
    };

    assign phase3_lower_W = {
        p3_lower4[0], p3_lower3[0], p3_lower2[0], p3_lower1[0]
    };


    // inverse = gamma^(-1)
    wire [3:0] phase3_inv_X;
    wire [3:0] phase3_inv_Y;
    wire [3:0] phase3_inv_Z;
    wire [3:0] phase3_inv_W;

    assign phase3_inv_X = {
        p3_inv_mask4[3], p3_inv_mask3[3],
        p3_inv_mask2[3], p3_inv_mask1[3]
    };

    assign phase3_inv_Y = {
        p3_inv_mask4[2], p3_inv_mask3[2],
        p3_inv_mask2[2], p3_inv_mask1[2]
    };

    assign phase3_inv_Z = {
        p3_inv_mask4[1], p3_inv_mask3[1],
        p3_inv_mask2[1], p3_inv_mask1[1]
    };

    assign phase3_inv_W = {
        p3_inv_mask4[0], p3_inv_mask3[0],
        p3_inv_mask2[0], p3_inv_mask1[0]
    };


    // -------------------------------------------------------------------------
    // GF(2^4) multiplications
    //
    // Canright composite-field inversion:
    //
    //   delta1 = gamma0 * gamma^(-1) = lower * inverse
    //   delta0 = gamma1 * gamma^(-1) = upper * inverse
    //
    // phase3_mult_out[7:4] = delta1
    // phase3_mult_out[3:0] = delta0
    // -------------------------------------------------------------------------

    wire [7:0] phase3_mult_out1;
    wire [7:0] phase3_mult_out2;
    wire [7:0] phase3_mult_out3;


    // delta0 = upper * inverse
    GF24MultiplierTI phase3_upper_multiplier (
        .X_i (phase3_upper_X),
        .Y_i (phase3_upper_Y),
        .Z_i (phase3_upper_Z),
        .W_i (phase3_upper_W),

        .K_i (phase3_inv_X),
        .L_i (phase3_inv_Y),
        .M_i (phase3_inv_Z),
        .N_i (phase3_inv_W),

        .A_o ({
            phase3_mult_out3[3],
            phase3_mult_out2[3],
            phase3_mult_out1[3]
        }),

        .B_o ({
            phase3_mult_out3[2],
            phase3_mult_out2[2],
            phase3_mult_out1[2]
        }),

        .C_o ({
            phase3_mult_out3[1],
            phase3_mult_out2[1],
            phase3_mult_out1[1]
        }),

        .D_o ({
            phase3_mult_out3[0],
            phase3_mult_out2[0],
            phase3_mult_out1[0]
        })
    );


    // delta1 = lower * inverse
    GF24MultiplierTI phase3_lower_multiplier (
        .X_i (phase3_lower_X),
        .Y_i (phase3_lower_Y),
        .Z_i (phase3_lower_Z),
        .W_i (phase3_lower_W),

        .K_i (phase3_inv_X),
        .L_i (phase3_inv_Y),
        .M_i (phase3_inv_Z),
        .N_i (phase3_inv_W),

        .A_o ({
            phase3_mult_out3[7],
            phase3_mult_out2[7],
            phase3_mult_out1[7]
        }),

        .B_o ({
            phase3_mult_out3[6],
            phase3_mult_out2[6],
            phase3_mult_out1[6]
        }),

        .C_o ({
            phase3_mult_out3[5],
            phase3_mult_out2[5],
            phase3_mult_out1[5]
        }),

        .D_o ({
            phase3_mult_out3[4],
            phase3_mult_out2[4],
            phase3_mult_out1[4]
        })
    );


    // -------------------------------------------------------------------------
    // Inverse linear mapping
    //
    // phase3_mult_outN[7:4] = delta1
    // phase3_mult_outN[3:0] = delta0
    // -------------------------------------------------------------------------

    wire [7:0] phase3_invmap_out1;
    wire [7:0] phase3_invmap_out2;
    wire [7:0] phase3_invmap_out3;

    GF24InvLinearMap inv_lm_share1 (
        .gamma1_i (phase3_mult_out1[7:4]),
        .gamma0_i (phase3_mult_out1[3:0]),
        .aes_o    (phase3_invmap_out1)
    );

    GF24InvLinearMap inv_lm_share2 (
        .gamma1_i (phase3_mult_out2[7:4]),
        .gamma0_i (phase3_mult_out2[3:0]),
        .aes_o    (phase3_invmap_out2)
    );

    GF24InvLinearMap inv_lm_share3 (
        .gamma1_i (phase3_mult_out3[7:4]),
        .gamma0_i (phase3_mult_out3[3:0]),
        .aes_o    (phase3_invmap_out3)
    );


    // AES affine constant
    assign out1 = phase3_invmap_out1 ^ 8'h63;
    assign out2 = phase3_invmap_out2;
    assign out3 = phase3_invmap_out3;
endmodule