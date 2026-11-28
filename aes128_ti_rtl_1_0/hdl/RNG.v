/*
 * File: RNG.v
 * Created Date: 2026-10-22 13:20:10
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Thu Oct 22 2026
 * Modified By: Masaki Morita
 */

// WARNING: This ia a 64-bit LFSR, NOT a cryptographically secure PRNG.

module RNG (
    input  wire        clk,
    input  wire        reset_n,
    input  wire        enable,

    input  wire        seed_valid,
    input  wire [63:0] seed,

    output wire [43:0] random_word
);
    reg [63:0] state;
    wire feedback = state[63] ^ state[62] ^ state[60] ^ state[59];

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n)
            state <= 64'hD3A5_9C71_6F20_B84E;
        else if (seed_valid)
            state <= (seed == 64'd0) ? 64'hD3A5_9C71_6F20_B84E : seed;
        else if (enable)
            state <= {state[62:0], feedback};
    end

    assign random_word = state[43:0];

endmodule
