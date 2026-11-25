/*
 * File: tb_InvLinearMap.v
 * Created Date: 2026-10-05 15:29:39
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Fri Oct 23 2026
 * Modified By: Masaki Morita
 */
 
`timescale 1ns/1ps

module tb_InvLinearMap;

integer result_file;

reg  [7:0] gamma_in;
reg  [7:0] expected;

wire [7:0] aes_out;

integer i;
integer fail;

GF24InvLinearMap u_inv_map (
    .gamma1_i(gamma_in[7:4]),
    .gamma0_i(gamma_in[3:0]),
    .aes_o(aes_out)
);

always @(*) begin
    case (gamma_in)
        8'h00: expected = 8'h00;
        8'h01: expected = 8'h24;
        8'h02: expected = 8'h03;
        8'h03: expected = 8'h27;
        8'h04: expected = 8'h04;
        8'h05: expected = 8'h20;
        8'h06: expected = 8'h07;
        8'h07: expected = 8'h23;
        8'h08: expected = 8'hDC;
        8'h09: expected = 8'hF8;
        8'h0A: expected = 8'hDF;
        8'h0B: expected = 8'hFB;
        8'h0C: expected = 8'hD8;
        8'h0D: expected = 8'hFC;
        8'h0E: expected = 8'hDB;
        8'h0F: expected = 8'hFF;
        8'h10: expected = 8'h0B;
        8'h11: expected = 8'h2F;
        8'h12: expected = 8'h08;
        8'h13: expected = 8'h2C;
        8'h14: expected = 8'h0F;
        8'h15: expected = 8'h2B;
        8'h16: expected = 8'h0C;
        8'h17: expected = 8'h28;
        8'h18: expected = 8'hD7;
        8'h19: expected = 8'hF3;
        8'h1A: expected = 8'hD4;
        8'h1B: expected = 8'hF0;
        8'h1C: expected = 8'hD3;
        8'h1D: expected = 8'hF7;
        8'h1E: expected = 8'hD0;
        8'h1F: expected = 8'hF4;
        8'h20: expected = 8'h9E;
        8'h21: expected = 8'hBA;
        8'h22: expected = 8'h9D;
        8'h23: expected = 8'hB9;
        8'h24: expected = 8'h9A;
        8'h25: expected = 8'hBE;
        8'h26: expected = 8'h99;
        8'h27: expected = 8'hBD;
        8'h28: expected = 8'h42;
        8'h29: expected = 8'h66;
        8'h2A: expected = 8'h41;
        8'h2B: expected = 8'h65;
        8'h2C: expected = 8'h46;
        8'h2D: expected = 8'h62;
        8'h2E: expected = 8'h45;
        8'h2F: expected = 8'h61;
        8'h30: expected = 8'h95;
        8'h31: expected = 8'hB1;
        8'h32: expected = 8'h96;
        8'h33: expected = 8'hB2;
        8'h34: expected = 8'h91;
        8'h35: expected = 8'hB5;
        8'h36: expected = 8'h92;
        8'h37: expected = 8'hB6;
        8'h38: expected = 8'h49;
        8'h39: expected = 8'h6D;
        8'h3A: expected = 8'h4A;
        8'h3B: expected = 8'h6E;
        8'h3C: expected = 8'h4D;
        8'h3D: expected = 8'h69;
        8'h3E: expected = 8'h4E;
        8'h3F: expected = 8'h6A;
        8'h40: expected = 8'h2D;
        8'h41: expected = 8'h09;
        8'h42: expected = 8'h2E;
        8'h43: expected = 8'h0A;
        8'h44: expected = 8'h29;
        8'h45: expected = 8'h0D;
        8'h46: expected = 8'h2A;
        8'h47: expected = 8'h0E;
        8'h48: expected = 8'hF1;
        8'h49: expected = 8'hD5;
        8'h4A: expected = 8'hF2;
        8'h4B: expected = 8'hD6;
        8'h4C: expected = 8'hF5;
        8'h4D: expected = 8'hD1;
        8'h4E: expected = 8'hF6;
        8'h4F: expected = 8'hD2;
        8'h50: expected = 8'h26;
        8'h51: expected = 8'h02;
        8'h52: expected = 8'h25;
        8'h53: expected = 8'h01;
        8'h54: expected = 8'h22;
        8'h55: expected = 8'h06;
        8'h56: expected = 8'h21;
        8'h57: expected = 8'h05;
        8'h58: expected = 8'hFA;
        8'h59: expected = 8'hDE;
        8'h5A: expected = 8'hF9;
        8'h5B: expected = 8'hDD;
        8'h5C: expected = 8'hFE;
        8'h5D: expected = 8'hDA;
        8'h5E: expected = 8'hFD;
        8'h5F: expected = 8'hD9;
        8'h60: expected = 8'hB3;
        8'h61: expected = 8'h97;
        8'h62: expected = 8'hB0;
        8'h63: expected = 8'h94;
        8'h64: expected = 8'hB7;
        8'h65: expected = 8'h93;
        8'h66: expected = 8'hB4;
        8'h67: expected = 8'h90;
        8'h68: expected = 8'h6F;
        8'h69: expected = 8'h4B;
        8'h6A: expected = 8'h6C;
        8'h6B: expected = 8'h48;
        8'h6C: expected = 8'h6B;
        8'h6D: expected = 8'h4F;
        8'h6E: expected = 8'h68;
        8'h6F: expected = 8'h4C;
        8'h70: expected = 8'hB8;
        8'h71: expected = 8'h9C;
        8'h72: expected = 8'hBB;
        8'h73: expected = 8'h9F;
        8'h74: expected = 8'hBC;
        8'h75: expected = 8'h98;
        8'h76: expected = 8'hBF;
        8'h77: expected = 8'h9B;
        8'h78: expected = 8'h64;
        8'h79: expected = 8'h40;
        8'h7A: expected = 8'h67;
        8'h7B: expected = 8'h43;
        8'h7C: expected = 8'h60;
        8'h7D: expected = 8'h44;
        8'h7E: expected = 8'h63;
        8'h7F: expected = 8'h47;
        8'h80: expected = 8'h58;
        8'h81: expected = 8'h7C;
        8'h82: expected = 8'h5B;
        8'h83: expected = 8'h7F;
        8'h84: expected = 8'h5C;
        8'h85: expected = 8'h78;
        8'h86: expected = 8'h5F;
        8'h87: expected = 8'h7B;
        8'h88: expected = 8'h84;
        8'h89: expected = 8'hA0;
        8'h8A: expected = 8'h87;
        8'h8B: expected = 8'hA3;
        8'h8C: expected = 8'h80;
        8'h8D: expected = 8'hA4;
        8'h8E: expected = 8'h83;
        8'h8F: expected = 8'hA7;
        8'h90: expected = 8'h53;
        8'h91: expected = 8'h77;
        8'h92: expected = 8'h50;
        8'h93: expected = 8'h74;
        8'h94: expected = 8'h57;
        8'h95: expected = 8'h73;
        8'h96: expected = 8'h54;
        8'h97: expected = 8'h70;
        8'h98: expected = 8'h8F;
        8'h99: expected = 8'hAB;
        8'h9A: expected = 8'h8C;
        8'h9B: expected = 8'hA8;
        8'h9C: expected = 8'h8B;
        8'h9D: expected = 8'hAF;
        8'h9E: expected = 8'h88;
        8'h9F: expected = 8'hAC;
        8'hA0: expected = 8'hC6;
        8'hA1: expected = 8'hE2;
        8'hA2: expected = 8'hC5;
        8'hA3: expected = 8'hE1;
        8'hA4: expected = 8'hC2;
        8'hA5: expected = 8'hE6;
        8'hA6: expected = 8'hC1;
        8'hA7: expected = 8'hE5;
        8'hA8: expected = 8'h1A;
        8'hA9: expected = 8'h3E;
        8'hAA: expected = 8'h19;
        8'hAB: expected = 8'h3D;
        8'hAC: expected = 8'h1E;
        8'hAD: expected = 8'h3A;
        8'hAE: expected = 8'h1D;
        8'hAF: expected = 8'h39;
        8'hB0: expected = 8'hCD;
        8'hB1: expected = 8'hE9;
        8'hB2: expected = 8'hCE;
        8'hB3: expected = 8'hEA;
        8'hB4: expected = 8'hC9;
        8'hB5: expected = 8'hED;
        8'hB6: expected = 8'hCA;
        8'hB7: expected = 8'hEE;
        8'hB8: expected = 8'h11;
        8'hB9: expected = 8'h35;
        8'hBA: expected = 8'h12;
        8'hBB: expected = 8'h36;
        8'hBC: expected = 8'h15;
        8'hBD: expected = 8'h31;
        8'hBE: expected = 8'h16;
        8'hBF: expected = 8'h32;
        8'hC0: expected = 8'h75;
        8'hC1: expected = 8'h51;
        8'hC2: expected = 8'h76;
        8'hC3: expected = 8'h52;
        8'hC4: expected = 8'h71;
        8'hC5: expected = 8'h55;
        8'hC6: expected = 8'h72;
        8'hC7: expected = 8'h56;
        8'hC8: expected = 8'hA9;
        8'hC9: expected = 8'h8D;
        8'hCA: expected = 8'hAA;
        8'hCB: expected = 8'h8E;
        8'hCC: expected = 8'hAD;
        8'hCD: expected = 8'h89;
        8'hCE: expected = 8'hAE;
        8'hCF: expected = 8'h8A;
        8'hD0: expected = 8'h7E;
        8'hD1: expected = 8'h5A;
        8'hD2: expected = 8'h7D;
        8'hD3: expected = 8'h59;
        8'hD4: expected = 8'h7A;
        8'hD5: expected = 8'h5E;
        8'hD6: expected = 8'h79;
        8'hD7: expected = 8'h5D;
        8'hD8: expected = 8'hA2;
        8'hD9: expected = 8'h86;
        8'hDA: expected = 8'hA1;
        8'hDB: expected = 8'h85;
        8'hDC: expected = 8'hA6;
        8'hDD: expected = 8'h82;
        8'hDE: expected = 8'hA5;
        8'hDF: expected = 8'h81;
        8'hE0: expected = 8'hEB;
        8'hE1: expected = 8'hCF;
        8'hE2: expected = 8'hE8;
        8'hE3: expected = 8'hCC;
        8'hE4: expected = 8'hEF;
        8'hE5: expected = 8'hCB;
        8'hE6: expected = 8'hEC;
        8'hE7: expected = 8'hC8;
        8'hE8: expected = 8'h37;
        8'hE9: expected = 8'h13;
        8'hEA: expected = 8'h34;
        8'hEB: expected = 8'h10;
        8'hEC: expected = 8'h33;
        8'hED: expected = 8'h17;
        8'hEE: expected = 8'h30;
        8'hEF: expected = 8'h14;
        8'hF0: expected = 8'hE0;
        8'hF1: expected = 8'hC4;
        8'hF2: expected = 8'hE3;
        8'hF3: expected = 8'hC7;
        8'hF4: expected = 8'hE4;
        8'hF5: expected = 8'hC0;
        8'hF6: expected = 8'hE7;
        8'hF7: expected = 8'hC3;
        8'hF8: expected = 8'h3C;
        8'hF9: expected = 8'h18;
        8'hFA: expected = 8'h3F;
        8'hFB: expected = 8'h1B;
        8'hFC: expected = 8'h38;
        8'hFD: expected = 8'h1C;
        8'hFE: expected = 8'h3B;
        8'hFF: expected = 8'h1F;
    endcase
end

initial begin
    fail = 0;
    for (i = 0; i < 256; i = i + 1) begin

        gamma_in = i;
        #1;

        if (aes_out !== expected) begin

            fail = fail + 1;

            $display(
                "[tb_InvLinearMap] FAIL input=%02x output=%02x expected=%02x",
                gamma_in, aes_out, expected
                );
        end
    end

    if (fail == 0) begin
        $display("[tb_InvLinearMap] PASS 256/256");

        result_file = $fopen("test_result.txt", "w");
        $fdisplay(result_file, "PASS");
        $fclose(result_file);

    end
    else begin
        $display("[tb_InvLinearMap] FAIL %0d cases", fail);

        result_file = $fopen("test_result.txt", "w");
        $fdisplay(result_file, "FAIL");
        $fclose(result_file);
    end

    $finish;

end

endmodule