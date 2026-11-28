/*
 * File: StateArray.v
 * Created Date: 2026-10-07 16:42:01
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Wed Oct 21 2026
 * Modified By: Masaki Morita
 */

module StateArray(
    input  wire        clk,
    input  wire        rst,

    input  wire [15:0] sbout12,
    input  wire [7:0]  p3out,

    // Resharing
    input  wire [7:0]  mask2,
    input  wire [7:0]  mask3,
    
    // Control
    input  wire        shiftrows_en,
    input  wire        mixcolumns_en,
    input  wire        normalshift_en,
    input  wire        sig1,
    input  wire        sig2,

    // To S-box datapath
    output wire [15:0]  sbin34,

    // MixColumns
    output wire [63:0]  mc_in,
    input  wire [63:0]  mc_out
);


// State Registers, each contains 2 shares of 8-bit data
reg [15:0] S00, S01, S02, S03;
reg [15:0] S10, S11, S12, S13;
reg [15:0] S20, S21, S22, S23;
reg [15:0] S30, S31, S32, S33;

always @(posedge clk) begin
    if (rst) begin
        S00 <= 16'b0;
        S01 <= 16'b0;
        S02 <= 16'b0;
        S03 <= 16'b0;

        S10 <= 16'b0;
        S11 <= 16'b0;
        S12 <= 16'b0;
        S13 <= 16'b0;

        S20 <= 16'b0;
        S21 <= 16'b0;
        S22 <= 16'b0;
        S23 <= 16'b0;

        S30 <= 16'b0;
        S31 <= 16'b0;
        S32 <= 16'b0;
        S33 <= 16'b0;
    end
    else begin
        if (mixcolumns_en) begin
            // MixColumns: Irregular Vertical Shift
            S00 <= S01;
            S01 <= S02;
            S02 <= S03;
            S03 <= mc_out[63:48];

            S10 <= S11;
            S11 <= S12;
            S12 <= S13;
            S13 <= mc_out[47:32];

            S20 <= S21;
            S21 <= S22;
            S22 <= S23;
            S23 <= mc_out[31:16];

            S30 <= S31;
            S31 <= S32;
            S32 <= S33;
            S33 <= mc_out[15:0];
        end
        else if (shiftrows_en) begin
            // ShiftRows: Irregular Horizontal Shift
            S00 <= S00;
            S01 <= S01;
            S02 <= S02;
            S03 <= S03;

            S10 <= S11;
            S11 <= S12;
            S12 <= S13;
            S13 <= S10;

            S20 <= S22;
            S21 <= S23;
            S22 <= S20;
            S23 <= S21;

            S30 <= S33 ^ ({8'b0, p3out} & {16{sig2}});
            S31 <= S30;
            S32 <= S31;
            S33 <= S32;
        end
        else if (normalshift_en) begin
            // Normal Shift
            S00 <= S01 ^ ({mask2, mask3} & {16{sig1}});
            S01 <= S02;
            S02 <= S03;
            S03 <= S10;

            S10 <= S11;
            S11 <= S12;
            S12 <= S13;
            S13 <= S20;

            S20 <= S21;
            S21 <= S22;
            S22 <= S23;
            S23 <= S30;

            S30 <= S31;
            S31 <= S32;
            S32 <= S33 ^ ({8'b0, p3out} & {16{sig2}});
            S33 <= sbout12;
        end
    end
end

assign sbin34 = S00;

assign mc_in = {
    S00,
    S10,
    S20,
    S30
};



endmodule