/*
 * File: KeyArray.v
 * Created Date: 2026-10-09 17:33:47
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Thu Oct 22 2026
 * Modified By: Masaki Morita
 */


module KeyArray(
    input wire         clk,
    input wire         rst,
    
    // TI S-box output
    input wire [15:0]  sbout12,
    
    input  wire [15:0] p0out,
    input  wire [7:0]  p3out,
    input  wire [15:0] initial_key,

    input  wire [15:0] rcon,

    // Control signals
    input  wire        sig3,
    input  wire        sig4,
    input  wire        sig5,
    input  wire        sig6,
    input  wire        normalshift_en,
    input  wire        k13_self,
    input  wire        k13_shift_en,
    input  wire        sendkeytosbox_en,
    input  wire        reckeyfromsbox_en,
    input  wire        rconxor_en,
    input  wire        initial_round,

    // Resharing
    input  wire [7:0]  mask2,
    input  wire [7:0]  mask3,

    // Outputs
    output wire [15:0] rndkeyi,
    output wire [15:0] sbin34
);


reg [15:0] K00, K01, K02, K03;
reg [15:0] K10, K11, K12, K13;
reg [15:0] K20, K21, K22, K23;
reg [15:0] K30, K31, K32, K33;

wire [15:0] mask23 = {mask2, mask3};

always @(posedge clk) begin
    if (rst) begin
        K00 <= 16'b0;
        K01 <= 16'b0;
        K02 <= 16'b0;
        K03 <= 16'b0;

        K10 <= 16'b0;
        K11 <= 16'b0;
        K12 <= 16'b0;
        K13 <= 16'b0;

        K20 <= 16'b0;
        K21 <= 16'b0;
        K22 <= 16'b0;
        K23 <= 16'b0;

        K30 <= 16'b0;
        K31 <= 16'b0;
        K32 <= 16'b0;
        K33 <= 16'b0;
    end
    else begin
        if (normalshift_en) begin
            // Deactivate xor at K00 and K23 on the first round
            K00 <= K01 ^ (K00 & {16{sig3 && !initial_round}});
            K01 <= K02;
            K02 <= K03;
            K03 <= K10;

            K10 <= K11;
            K11 <= K12;
            K12 <= K13;
            K13 <= K20;

            K20 <= K21;
            K21 <= K22;
            K22 <= K23;
            K23 <= K30 ^ ({8'b0, p3out} & {16{sig6 && !initial_round}});

            K30 <= K31;
            K31 <= K32;
            K32 <= K33;
            K33 <= initial_round ? initial_key : rndkeyi;
        end
        else begin
            if(k13_shift_en) begin
                if (k13_self) begin
                    K13 <= K13 ^ (mask23 & {16{sig4}});
                end
                else begin
                    K13 <= K23 ^ (mask23 & {16{sig4}});
                end
            end
            if (sendkeytosbox_en) begin
                K03 <= K13 ^ (p0out & {16{sig5}});
                K23 <= K33;
                K33 <= K03;
            end
            if (reckeyfromsbox_en) begin
                K00 <= K10;
                K10 <= K20;
                K20 <= K30 ^ ({8'b0, p3out} & {16{sig6}});
                K30 <= K00 ^ sbout12 ^ (rcon & {16{rconxor_en}});
            end
        end
    end
end

assign rndkeyi = K00;
assign sbin34 = K13;

endmodule
