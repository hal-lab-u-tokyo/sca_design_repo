/*
 * File: AESCore_TI.v
 * Created Date: 2026-10-15 18:45:41
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Thu Oct 22 2026
 * Modified By: Masaki Morita
 */

module AES128_TI_Core (
    input wire clk,
    input wire reset_n,

    input wire [127:0] i_key,
    input wire i_key_valid,

    input wire [127:0] i_plaintext,
    input wire i_plaintext_valid,

    input wire [511:0] i_init_random,
    input wire [19:0] i_random,
    input wire [7:0]  mask1,
    input wire [7:0]  mask2,
    input wire [7:0]  mask3,

    output wire [127:0] o_ciphertext,
    output wire o_ciphertext_valid,
    output wire o_busy
);

    // ----------------------------------------
    // Internal signals
    // ----------------------------------------

    reg [4:0] cycle_counter;
    reg [3:0] round_counter;
    reg running;

    // StateArray control
    reg state_normalshift_en;
    reg shiftrows_en;
    reg mixcolumns_en;

    // KeyArray control signals
    reg key_normalshift_en;
    reg k13_self;
    reg k13_shift_en;
    reg sendkeytosbox_en;
    reg reckeyfromsbox_en;
    reg rconxor_en;

    // Other control signals
    reg sig1;
    reg sig2;
    reg sig3;
    reg sig4;
    reg sig5;
    reg sig6;

    // Module I/Os
    // StateArray
    wire [15:0] statesb_in_34;

    // Mixcolumns
    wire [63:0] mc_in;
    wire [63:0] mc_out;

    // KeyArray
    wire [15:0] keysb_in_34;
    wire [15:0] rndkeyi;


    // S-box
    reg sb_input_en;
    wire [7:0] sb_in1;
    wire [7:0] sb_in2;
    wire [7:0] sb_in3;
    wire [7:0] sb_in4;

    wire [7:0] sb_out1;
    wire [7:0] sb_out2;
    wire [7:0] sb_out3;

    // P0 / P3 registers
    reg [15:0] p0_reg;
    reg [7:0]  p3_reg;

    // Round constant register
    reg [15:0] rcon;

    // AES round control
    wire initial_round;
    wire final_round;
    wire output_round;
    assign initial_round = (round_counter == 4'd0);
    assign final_round   = (round_counter == 4'd9);
    assign output_round  = (round_counter == 4'd10);

    // Initial input index
    wire [3:0] init_index;
    
    // Initial inputs
    wire [31:0] init_pt;
    wire [15:0] init_key;

    reg [127:0] ciphertext_reg;
    wire [3:0] output_index;
    reg ciphertext_valid_reg;

    // ----------------------------------------
    // 2 Share representation of the key and plaintext
    // ----------------------------------------
    wire [127:0] pt_mask1, pt_mask2, pt_mask3;
    wire [127:0] key_mask;

    assign pt_mask1 = i_init_random[127:0];
    assign pt_mask2 = i_init_random[255:128];
    assign pt_mask3 = i_init_random[383:256];
    assign key_mask = i_init_random[511:384];

    wire [31:0] pt_byte [0:15];
    wire [15:0] key_byte  [0:15];

    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin

            // Plaintext: 4 shares
            assign pt_byte[i] = {
                i_plaintext[127-8*i -: 8]
                    ^ pt_mask1[127-8*i -: 8]
                    ^ pt_mask2[127-8*i -: 8]
                    ^ pt_mask3[127-8*i -: 8],
                pt_mask1[127-8*i -: 8],
                pt_mask2[127-8*i -: 8],
                pt_mask3[127-8*i -: 8]
            };

            // Key: 2 shares
            assign key_byte[i] = {
                i_key[127-8*i -: 8] ^ key_mask[127-8*i -: 8],
                key_mask[127-8*i -: 8]
            };

        end
    endgenerate
    // ----------------------------------------
    // StateArray
    // ----------------------------------------

    StateArray u_state_array (
        .clk            (clk),
        .rst            (!reset_n),

        .sbout12        ({sb_out1, sb_out2}),
        .p3out          (p3_reg),

        .mask2          (mask2),
        .mask3          (mask3),

        .shiftrows_en   (shiftrows_en),
        .mixcolumns_en  (mixcolumns_en),
        .normalshift_en (state_normalshift_en),
        .sig1           (sig1),
        .sig2           (sig2),

        .sbin34         (statesb_in_34),

        .mc_in          (mc_in),
        .mc_out         (mc_out)
    );

    // ----------------------------------------
    // MixColumns
    // ----------------------------------------

    Mixcolumns u_mixcolumns (
        .mc_in  (mc_in),
        .mc_out (mc_out)
    );

    // ----------------------------------------
    // KeyArray
    // ----------------------------------------

    KeyArray u_key_array (
        .clk                (clk),
        .rst                (!reset_n),

        // TI S-box output
        .sbout12            ({sb_out1, sb_out2}),

        // P0 / P3 registers
        .p0out              (p0_reg),
        .p3out              (p3_reg),
        .initial_key        (init_key),

        // Round constant
        .rcon               (rcon),

        // Control signals
        .sig3               (sig3),
        .sig4               (sig4),
        .sig5               (sig5),
        .sig6               (sig6),
        .normalshift_en     (key_normalshift_en),
        .k13_self           (k13_self),
        .k13_shift_en       (k13_shift_en),
        .sendkeytosbox_en   (sendkeytosbox_en),
        .reckeyfromsbox_en  (reckeyfromsbox_en),
        .rconxor_en         (rconxor_en),
        .initial_round      (initial_round),

        // Resharing
        .mask2              (mask2),
        .mask3              (mask3),

        // Outputs
        .rndkeyi            (rndkeyi),
        .sbin34             (keysb_in_34)
    );

    // ----------------------------------------
    // P0 Register
    // ----------------------------------------

    wire [15:0] p0_in;

    assign p0_in =
        ({(mask1 ^ mask2 ^ mask3), mask1} & {16{sig1}}) | ({mask2, mask3} & {16{sig4}});

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            p0_reg <= 16'b0;
        end
        else begin
            p0_reg <= p0_in;
        end
    end

    // ----------------------------------------
    // P3 Register
    // ----------------------------------------

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            p3_reg <= 8'b0;
        end
        else begin
            p3_reg <= sb_out3;
        end
    end

    // ----------------------------------------
    // Round Constant
    // ----------------------------------------

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            rcon <= 16'h0100;
        end
        else if (!running) begin
            rcon <= 16'h0100;
        end
        else if (cycle_counter == 5'd22) begin
            rcon <= {
                (rcon[15:8] << 1) ^
                (rcon[15] ? 8'h1B : 8'h00),
                8'h00
            };
        end
    end

    // ----------------------------------------
    // TI S-box
    // ----------------------------------------

    SBox_TI u_sbox (
        .clk  (clk),

        .in1  (sb_in1),
        .in2  (sb_in2),
        .in3  (sb_in3),
        .in4  (sb_in4),

        .r1   (i_random[3:0]),
        .r2   (i_random[7:4]),
        .r3   (i_random[11:8]),
        .r4   (i_random[15:12]),
        .r5   (i_random[19:16]),

        .out1 (sb_out1),
        .out2 (sb_out2),
        .out3 (sb_out3)
    );

    // ----------------------------------------
    // Cycle Counter
    // ----------------------------------------

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            cycle_counter <= 5'd0;
            round_counter <= 4'd0;
            running       <= 1'b0;
        end
        else begin
            if (!running) begin
                if (i_plaintext_valid && i_key_valid) begin
                    running       <= 1'b1;
                    cycle_counter <= 5'd0;
                    round_counter <= 4'd0;
                end
            end
            else begin
                if (output_round) begin
                    // Output: 16 cycles
                    if (cycle_counter == 5'd15) begin
                        cycle_counter <= 5'd0;
                        running       <= 1'b0;
                    end
                    else begin
                        cycle_counter <= cycle_counter + 1'b1;
                    end
                end
                else begin
                    // AES Round: 23 cycles
                    if (cycle_counter == 5'd22) begin
                        cycle_counter <= 5'd0;
                        round_counter <= round_counter + 1'b1;
                    end
                    else begin
                        cycle_counter <= cycle_counter + 1'b1;
                    end
                end
            end
        end
    end

    // ----------------------------------------
    // StateArray & KeyArray Controller
    // ----------------------------------------

    always @(*) begin

        // Default: Hold
        state_normalshift_en = 1'b0;
        shiftrows_en         = 1'b0;
        mixcolumns_en        = 1'b0;

        key_normalshift_en  = 1'b0;
        k13_self             = 1'b0;
        k13_shift_en         = 1'b0;
        sendkeytosbox_en     = 1'b0;
        reckeyfromsbox_en    = 1'b0;
        rconxor_en           = 1'b0;
        
        sig1 = 1'b0;
        sig2 = 1'b0;
        sig3 = 1'b0;
        sig4 = 1'b0;
        sig5 = 1'b0;
        sig6 = 1'b0;

        sb_input_en = 1'b0;

        if (running) begin

            // StateArray

            // C1 - C16
            sig1 = (cycle_counter <= 5'd15);
            // C1 - C18
            state_normalshift_en =
             (cycle_counter <= 5'd17);
            // C4 - C19
            sig2 =
             (cycle_counter >= 5'd3 && cycle_counter <= 5'd18);
            // C19
            shiftrows_en =
             (cycle_counter == 5'd18);
            // C20 - C23
            // TODO: Disable in the final round
            mixcolumns_en =
             !final_round && (cycle_counter >= 5'd19 && cycle_counter <= 5'd22);

            // KeyArray

            // C1 - C16
            key_normalshift_en =
             (cycle_counter <= 5'd15);
            // C1 - C16: 3 cycles High, 1 cycle Low
            sig3 =
             key_normalshift_en && (cycle_counter[1:0] != 2'b11);
            // C17 - C20
            sig4 =
             (cycle_counter >= 5'd16 && cycle_counter <= 5'd19);
            // K13 update: C17 - C21
            k13_shift_en =
             (cycle_counter >= 5'd16 && cycle_counter <= 5'd20);
            // C17 only
            k13_self =
             (cycle_counter == 5'd16);
            // C18 - C21
            sendkeytosbox_en =
             (cycle_counter >= 5'd17 &&
                                cycle_counter <= 5'd20);
            sig5 = sendkeytosbox_en;
            // C20 - C23
            reckeyfromsbox_en
                = (cycle_counter >= 5'd19 && cycle_counter <= 5'd22);
            // C21 - C23, C0
            sig6
             = (cycle_counter >= 5'd20 && cycle_counter <= 5'd22) || (cycle_counter == 5'd0);
            //  C20
            rconxor_en
             = (cycle_counter == 5'd19);

            // C1 - C16, C18 - C21
            sb_input_en =
             (cycle_counter <= 5'd15) || (cycle_counter >= 5'd17 && cycle_counter <= 5'd20);

        end
    end

    // ----------------------------------------
    // Cross Module Control
    // ----------------------------------------

    // Swtich row and column due to state ordering
    assign init_index = {cycle_counter[1:0], cycle_counter[3:2]};


    assign init_pt  = pt_byte[init_index];
    assign init_key = key_byte[init_index];

    // AddRoundKey (State path)
    wire [15:0] state_input;
    wire [15:0] key_input;

    assign state_input = initial_round ? init_pt[15:0] : statesb_in_34;

    assign key_input = initial_round ? init_key : rndkeyi;

    wire [15:0] state_addroundkey;
    assign state_addroundkey = state_input ^ key_input;

    // MUX: State / Key
    wire [15:0] sb_in12;
    assign sb_in12 = sig1 ? state_addroundkey : keysb_in_34;

    // S-box inputs 3, 4
    wire [15:0] sb_in34;
    assign sb_in34 =
        (initial_round && sig1) ? init_pt[31:16] : p0_reg;

    // S-box inputs
    assign sb_in1 = sb_in12[15:8] & {8{sb_input_en}};
    assign sb_in2 = sb_in12[7:0]  & {8{sb_input_en}};
    assign sb_in3 = sb_in34[15:8] & {8{sb_input_en}};
    assign sb_in4 = sb_in34[7:0]  & {8{sb_input_en}};

    // Output
    wire [15:0] output_byte;
    assign output_byte = state_addroundkey ^ p0_reg;

    // ----------------------------------------
    // Output Control
    // ----------------------------------------
    assign o_busy = running;
    assign output_index = {cycle_counter[1:0], cycle_counter[3:2]};

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            ciphertext_reg <= 128'b0;
        end
        else if (running && output_round) begin
            ciphertext_reg[127 - 8*output_index -: 8]
                <= output_byte[15:8] ^ output_byte[7:0];
        end
    end

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            ciphertext_valid_reg <= 1'b0;
        end
        else begin
            ciphertext_valid_reg <= running && output_round && (cycle_counter == 5'd15);
        end
    end

    assign o_ciphertext       = ciphertext_reg;
    assign o_ciphertext_valid = ciphertext_valid_reg;

endmodule