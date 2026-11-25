/*
 * File: aes128_ti_top.v
 * Created Date: 2026-10-22 13:20:28
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Thu Oct 22 2026
 * Modified By: Masaki Morita
 */

// Precompute 512-bit initialization masks and 246 x 44-bit

module aes128_ti_top (
    input  wire         clk,
    input  wire         reset_n,
    input  wire         start,        
    input  wire [127:0] i_key,
    input  wire [127:0] i_plaintext,
    input  wire         seed_valid,
    input  wire [63:0]  seed,
    output wire [127:0] o_ciphertext,
    output wire         o_ciphertext_valid,
    output wire         busy,
    output wire         ready
);
    localparam   [1:0] IDLE=2'd0, FILL=2'd1, LAUNCH=2'd2, RUN=2'd3;
    localparam integer INIT_WORDS=12; 
    localparam integer RUN_WORDS=246; 

    reg  [1:0]   phase;
    reg  [8:0]   fill_idx;
    reg  [8:0]   read_idx;
    reg  [527:0] init_buffer;
    reg  [127:0] key_reg, plaintext_reg;
    wire [43:0]  prng_word;
    wire         core_busy, core_valid;
    wire [127:0] core_ciphertext;
    reg          core_key_valid, core_plaintext_valid;
    reg  [127:0] result_reg;
    reg          result_valid;

    wire fill_init = (fill_idx < INIT_WORDS);
    wire prng_enable = (phase == FILL);
    RNG u_prng (
        .clk                (clk), 
        .reset_n            (reset_n), 
        .enable             (prng_enable),

        .seed_valid         (seed_valid && phase==IDLE), 
        .seed               (seed),

        .random_word        (prng_word)
    );

    (* ram_style = "block" *)
    reg  [43:0]  runtime_mem [0:RUN_WORDS-1];
    reg  [43:0]  runtime_word;
    reg  [8:0]   ram_read_addr;

    assign busy = (phase != IDLE);
    assign ready = (phase == IDLE);
    assign o_ciphertext = result_reg;
    assign o_ciphertext_valid = result_valid;

    AES128_TI_Core u_core (
        .clk                (clk), 
        .reset_n            (reset_n),
        
        .i_key              (key_reg), 
        .i_key_valid        (core_key_valid),
        
        .i_plaintext        (plaintext_reg), 
        .i_plaintext_valid  (core_plaintext_valid),

        .i_init_random      (init_buffer[511:0]),
        .i_random           (runtime_word[19:0]),
        .mask1              (runtime_word[27:20]),
        .mask2              (runtime_word[35:28]),
        .mask3              (runtime_word[43:36]),

        .o_ciphertext       (core_ciphertext),
        .o_ciphertext_valid (core_valid), 
        .o_busy             (core_busy)
    );

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            phase <= IDLE;
            fill_idx <= 0;
            read_idx <= 0;
            init_buffer <= 0;
            key_reg <= 0;
            plaintext_reg <= 0;
            core_key_valid <= 0;
            core_plaintext_valid <= 0;
            result_reg <= 0;
            result_valid <= 0;
        end else begin
            core_key_valid <= 0;
            core_plaintext_valid <= 0;
            result_valid <= 0;
            case (phase)
                IDLE: if (start && !seed_valid) begin
                    key_reg <= i_key;
                    plaintext_reg <= i_plaintext;
                    fill_idx <= 0;
                    read_idx <= 0;
                    init_buffer <= 0;
                    phase <= FILL;
                end
                FILL: begin
                    if (fill_init)
                        init_buffer[fill_idx*44 +: 44] <= prng_word;
                    if (fill_idx == INIT_WORDS+RUN_WORDS-1) begin
                        read_idx <= 0;
                        phase <= LAUNCH;
                    end 
                    else
                        fill_idx <= fill_idx + 1'b1;
                end
                LAUNCH: begin
                    core_key_valid <= 1;
                    core_plaintext_valid <= 1;
                    phase <= RUN;
                end
                RUN: begin
                    if (core_valid) begin
                        result_reg <= core_ciphertext;
                        result_valid <= 1;
                        phase <= IDLE;
                    end 
                    else if (core_busy && read_idx < RUN_WORDS-1)
                        read_idx <= read_idx + 1'b1;
                end
                default: phase <= IDLE;
            endcase
        end
    end

    always @(*) begin
        if (phase == LAUNCH)
            ram_read_addr = 9'd0;
        else if (phase == RUN && core_busy && read_idx < RUN_WORDS-1)
            ram_read_addr = read_idx + 1'b1;
        else
            ram_read_addr = read_idx;
    end

    always @(posedge clk) begin
        if (phase == FILL && !fill_init)
            runtime_mem[fill_idx-INIT_WORDS] <= prng_word;

        if (phase == LAUNCH || phase == RUN)
            runtime_word <= runtime_mem[ram_read_addr];
    end
endmodule
