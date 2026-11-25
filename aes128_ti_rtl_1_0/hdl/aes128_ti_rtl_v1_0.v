/*
 * File: aes128_ti_rtl_v1_0.v
 * Created Date: 2026-11-24 17:36:04
 * Author: Masaki Morita
 * Email: masaki-m545@g.ecc.u-tokyo.ac.jp
 * -----
 * Last Modified: Tue Nov 24 2026
 * Modified By: Masaki Morita
 */

// Board-independent AXI4-Lite wrapper for the existing TI AES design.
// i_external_trigger must be synchronous to s_axi_aclk.


module aes128_ti_rtl_v1_0 #(
    parameter integer C_S_AXI_ADDR_WIDTH = 6,
    parameter integer ENABLE_EXTERNAL_TRIGGER = 0
) (
    input  wire s_axi_aclk,
    input  wire s_axi_aresetn,
    input  wire [C_S_AXI_ADDR_WIDTH-1:0] s_axi_awaddr,
    input  wire [2:0] s_axi_awprot,
    input  wire s_axi_awvalid,
    output wire s_axi_awready,
    input  wire [31:0] s_axi_wdata,
    input  wire [3:0] s_axi_wstrb,
    input  wire s_axi_wvalid,
    output wire s_axi_wready,
    output wire [1:0] s_axi_bresp,
    output wire s_axi_bvalid,
    input  wire s_axi_bready,
    input  wire [C_S_AXI_ADDR_WIDTH-1:0] s_axi_araddr,
    input  wire [2:0] s_axi_arprot,
    input  wire s_axi_arvalid,
    output wire s_axi_arready,
    output wire [31:0] s_axi_rdata,
    output wire [1:0] s_axi_rresp,
    output wire s_axi_rvalid,
    input  wire s_axi_rready,
    input  wire i_external_trigger,
    output wire o_running,
    output wire o_ready
);
    wire [127:0] key, plaintext, ciphertext;
    wire [63:0] seed;
    wire start, seed_valid, ciphertext_valid, core_ready;

    aes128_ti_rtl_v1_0_S_AXI #(
        .C_S_AXI_ADDR_WIDTH(C_S_AXI_ADDR_WIDTH)
    ) u_regs (
        .s_axi_aclk(s_axi_aclk), .s_axi_aresetn(s_axi_aresetn),
        .s_axi_awaddr(s_axi_awaddr), .s_axi_awprot(s_axi_awprot),
        .s_axi_awvalid(s_axi_awvalid), .s_axi_awready(s_axi_awready),
        .s_axi_wdata(s_axi_wdata), .s_axi_wstrb(s_axi_wstrb),
        .s_axi_wvalid(s_axi_wvalid), .s_axi_wready(s_axi_wready),
        .s_axi_bresp(s_axi_bresp), .s_axi_bvalid(s_axi_bvalid),
        .s_axi_bready(s_axi_bready),
        .s_axi_araddr(s_axi_araddr), .s_axi_arprot(s_axi_arprot),
        .s_axi_arvalid(s_axi_arvalid), .s_axi_arready(s_axi_arready),
        .s_axi_rdata(s_axi_rdata), .s_axi_rresp(s_axi_rresp),
        .s_axi_rvalid(s_axi_rvalid), .s_axi_rready(s_axi_rready),
        .i_external_trigger(ENABLE_EXTERNAL_TRIGGER != 0 ? i_external_trigger : 1'b0),
        .o_ready(o_ready),
        .o_key(key), .o_plaintext(plaintext), .o_seed(seed),
        .o_start(start), .o_seed_valid(seed_valid),
        .i_busy(o_running), .i_ready(core_ready),
        .i_ciphertext(ciphertext), .i_ciphertext_valid(ciphertext_valid)
    );

    aes128_ti_top u_design (
        .clk(s_axi_aclk), .reset_n(s_axi_aresetn),
        .start(start), .i_key(key), .i_plaintext(plaintext),
        .seed_valid(seed_valid), .seed(seed),
        .o_ciphertext(ciphertext), .o_ciphertext_valid(ciphertext_valid),
        .busy(o_running), .ready(core_ready)
    );
endmodule
