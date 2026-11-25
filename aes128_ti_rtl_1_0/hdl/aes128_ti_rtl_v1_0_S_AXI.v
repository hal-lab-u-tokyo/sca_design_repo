// 32-bit AXI4-Lite register bank. C_S_AXI_ADDR_WIDTH must be at least 6.
// See docs/axi_interface.md for the register map and command semantics.
module aes128_ti_rtl_v1_0_S_AXI #(
    parameter integer C_S_AXI_ADDR_WIDTH = 6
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
    output reg  [1:0] s_axi_bresp,
    output reg  s_axi_bvalid,
    input  wire s_axi_bready,
    input  wire [C_S_AXI_ADDR_WIDTH-1:0] s_axi_araddr,
    input  wire [2:0] s_axi_arprot,
    input  wire s_axi_arvalid,
    output wire s_axi_arready,
    output reg  [31:0] s_axi_rdata,
    output reg  [1:0] s_axi_rresp,
    output reg  s_axi_rvalid,
    input  wire s_axi_rready,
    input  wire i_external_trigger,
    output wire o_ready,
    output wire [127:0] o_key,
    output wire [127:0] o_plaintext,
    output wire [63:0] o_seed,
    output reg  o_start,
    output reg  o_seed_valid,
    input  wire i_busy,
    input  wire i_ready,
    input  wire [127:0] i_ciphertext,
    input  wire i_ciphertext_valid
);
    reg [31:0] key_words [0:3];
    reg [31:0] plaintext_words [0:3];
    reg [63:0] seed_reg;
    reg [127:0] result_reg;
    reg done, rejected;
    reg external_trigger_delayed;

    // One write outstanding: address and data have independent holding slots.
    reg aw_pending, w_pending;
    reg [C_S_AXI_ADDR_WIDTH-1:0] awaddr_reg;
    reg [31:0] wdata_reg;
    reg [3:0] wstrb_reg;
    wire write_commit = aw_pending && w_pending && !s_axi_bvalid;
    wire external_request = i_external_trigger && !external_trigger_delayed;
    wire [31:0] byte_mask = {{8{wstrb_reg[3]}}, {8{wstrb_reg[2]}},
                            {8{wstrb_reg[1]}}, {8{wstrb_reg[0]}}};
    wire [31:0] command = wdata_reg & byte_mask;
    reg write_error;
    integer word_index, byte_index;

    assign o_key = {key_words[0], key_words[1], key_words[2], key_words[3]};
    assign o_plaintext = {plaintext_words[0], plaintext_words[1],
                          plaintext_words[2], plaintext_words[3]};
    assign o_seed = seed_reg;
    // Also close the dispatch and result-capture windows around aes128_ti_top.busy.
    assign o_ready = s_axi_aresetn && i_ready && !o_start &&
                     !o_seed_valid && !i_ciphertext_valid;
    assign s_axi_awready = s_axi_aresetn && !aw_pending && !s_axi_bvalid;
    assign s_axi_wready = s_axi_aresetn && !w_pending && !s_axi_bvalid;
    assign s_axi_arready = s_axi_aresetn && !s_axi_rvalid;

    // Protection attributes are accepted but do not restrict register access.
    always @(*) begin
        write_error = 1'b0;
        case (awaddr_reg)
            'h00, 'h04, 'h08, 'h0c, 'h10, 'h14, 'h18, 'h1c,
            'h38, 'h3c: write_error = (|wstrb_reg) && !o_ready;
            'h30: write_error = (|(command & 32'hfffffff0)) ||
                                (command[0] && command[1]) ||
                                ((command[0] || command[1]) && !o_ready);
            default: write_error = 1'b1;
        endcase
    end

    always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn) begin
            aw_pending <= 0;
            w_pending <= 0;
            awaddr_reg <= 0;
            wdata_reg <= 0;
            wstrb_reg <= 0;
            s_axi_bvalid <= 0;
            s_axi_bresp <= 0;
            s_axi_rvalid <= 0;
            s_axi_rdata <= 0;
            s_axi_rresp <= 0;
            seed_reg <= 0;
            result_reg <= 0;
            done <= 0;
            rejected <= 0;
            o_start <= 0;
            o_seed_valid <= 0;
            external_trigger_delayed <= 0;
            for (word_index = 0; word_index < 4; word_index = word_index + 1) begin
                key_words[word_index] <= 0;
                plaintext_words[word_index] <= 0;
            end
        end else begin
            o_start <= 0;
            o_seed_valid <= 0;
            external_trigger_delayed <= i_external_trigger;

            if (s_axi_awvalid && s_axi_awready) begin
                awaddr_reg <= s_axi_awaddr;
                aw_pending <= 1;
            end
            if (s_axi_wvalid && s_axi_wready) begin
                wdata_reg <= s_axi_wdata;
                wstrb_reg <= s_axi_wstrb;
                w_pending <= 1;
            end
            if (s_axi_bvalid && s_axi_bready)
                s_axi_bvalid <= 0;

            if (write_commit) begin
                aw_pending <= 0;
                w_pending <= 0;
                s_axi_bvalid <= 1;
                s_axi_bresp <= write_error ? 2'b10 : 2'b00;
                if (write_error) begin
                    rejected <= 1;
                end else begin
                    case (awaddr_reg)
                        'h00, 'h04, 'h08, 'h0c:
                            for (byte_index = 0; byte_index < 4; byte_index = byte_index + 1)
                                if (wstrb_reg[byte_index])
                                    key_words[awaddr_reg[3:2]][byte_index*8 +: 8]
                                        <= wdata_reg[byte_index*8 +: 8];
                        'h10, 'h14, 'h18, 'h1c:
                            for (byte_index = 0; byte_index < 4; byte_index = byte_index + 1)
                                if (wstrb_reg[byte_index])
                                    plaintext_words[awaddr_reg[3:2]][byte_index*8 +: 8]
                                        <= wdata_reg[byte_index*8 +: 8];
                        'h38, 'h3c:
                            for (byte_index = 0; byte_index < 4; byte_index = byte_index + 1)
                                if (wstrb_reg[byte_index])
                                    seed_reg[(awaddr_reg[2] ? 0 : 32)+byte_index*8 +: 8]
                                        <= wdata_reg[byte_index*8 +: 8];
                        'h30: begin
                            if (command[2]) done <= 0;
                            if (command[3]) rejected <= 0;
                            if (command[0]) begin
                                o_start <= 1;
                                done <= 0;
                            end
                            if (command[1]) o_seed_valid <= 1;
                        end
                    endcase
                end
            end

            // AXI write commits take priority over external triggers, including
            // configuration writes, so a trigger never samples a partial update.
            if (external_request) begin
                if (o_ready && !write_commit) begin
                    o_start <= 1;
                    done <= 0;
                end else begin
                    rejected <= 1;
                end
            end

            // Completion wins over a simultaneous software clear.
            if (i_ciphertext_valid) begin
                result_reg <= i_ciphertext;
                done <= 1;
            end

            if (s_axi_rvalid && s_axi_rready)
                s_axi_rvalid <= 0;
            if (s_axi_arvalid && s_axi_arready) begin
                s_axi_rvalid <= 1;
                s_axi_rresp <= 2'b00;
                case (s_axi_araddr)
                    'h00, 'h04, 'h08, 'h0c: s_axi_rdata <= key_words[s_axi_araddr[3:2]];
                    'h10, 'h14, 'h18, 'h1c: s_axi_rdata <= plaintext_words[s_axi_araddr[3:2]];
                    'h20: s_axi_rdata <= result_reg[127:96];
                    'h24: s_axi_rdata <= result_reg[95:64];
                    'h28: s_axi_rdata <= result_reg[63:32];
                    'h2c: s_axi_rdata <= result_reg[31:0];
                    'h30: s_axi_rdata <= 0;
                    'h34: s_axi_rdata <= {28'b0, rejected, done, o_ready, i_busy};
                    'h38: s_axi_rdata <= seed_reg[63:32];
                    'h3c: s_axi_rdata <= seed_reg[31:0];
                    default: begin
                        s_axi_rdata <= 0;
                        s_axi_rresp <= 2'b10;
                    end
                endcase
            end
        end
    end
endmodule
