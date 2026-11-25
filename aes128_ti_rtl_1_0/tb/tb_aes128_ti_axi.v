`timescale 1ns/1ps

module tb_aes128_ti_axi;
    parameter integer ENABLE_EXTERNAL_TRIGGER = 1;
    parameter integer C_S_AXI_ADDR_WIDTH = 12;
    reg clk = 0;
    always #5 clk = ~clk;
    reg reset_n = 0;
    reg [C_S_AXI_ADDR_WIDTH-1:0] awaddr = 0, araddr = 0;
    reg awvalid = 0, wvalid = 0, bready = 0, arvalid = 0, rready = 0;
    reg [31:0] wdata = 0;
    reg [3:0] wstrb = 0;
    reg external_trigger = 0;
    wire awready, wready, bvalid, arready, rvalid, running, ready;
    wire [1:0] bresp, rresp;
    wire [31:0] rdata;
    integer errors = 0;
    integer starts = 0, completions = 0;
    integer fill_cycles = 0, aes_cycles = 0;
    reg was_running = 0;
    reg b_stalled = 0, r_stalled = 0;
    reg [1:0] held_bresp, held_rresp;
    reg [31:0] held_rdata;
    reg [31:0] value;
    integer idx, before_starts, result_file;
    localparam [127:0] CT = 128'h69c4e0d86a7b0430d8cdb78070b4c55a;

    aes128_ti_rtl_v1_0 #(
        .C_S_AXI_ADDR_WIDTH(12),
        .ENABLE_EXTERNAL_TRIGGER(ENABLE_EXTERNAL_TRIGGER)
    ) dut (
        .s_axi_aclk(clk), .s_axi_aresetn(reset_n),
        .s_axi_awaddr(awaddr), .s_axi_awprot(3'b000),
        .s_axi_awvalid(awvalid), .s_axi_awready(awready),
        .s_axi_wdata(wdata), .s_axi_wstrb(wstrb),
        .s_axi_wvalid(wvalid), .s_axi_wready(wready),
        .s_axi_bresp(bresp), .s_axi_bvalid(bvalid), .s_axi_bready(bready),
        .s_axi_araddr(araddr), .s_axi_arprot(3'b000),
        .s_axi_arvalid(arvalid), .s_axi_arready(arready),
        .s_axi_rdata(rdata), .s_axi_rresp(rresp),
        .s_axi_rvalid(rvalid), .s_axi_rready(rready),
        .i_external_trigger(external_trigger), .o_running(running), .o_ready(ready)
    );

    task check;
        input condition;
        input [639:0] message;
        begin
            if (condition !== 1'b1) begin
                errors = errors + 1;
                $display("FAIL: %0s at %0t", message, $time);
            end
        end
    endtask

    // Independent AW/W drivers deliberately exercise all arrival orders.
    task send_aw;
        input [C_S_AXI_ADDR_WIDTH-1:0] addr;
        input integer delay_cycles;
        begin
            repeat (delay_cycles) @(negedge clk);
            @(negedge clk);
            awaddr = addr;
            awvalid = 1;
            @(posedge clk);
            while (!awready) @(posedge clk);
            @(negedge clk);
            awvalid = 0;
        end
    endtask

    task send_w;
        input [31:0] data;
        input [3:0] strobe;
        input integer delay_cycles;
        begin
            repeat (delay_cycles) @(negedge clk);
            @(negedge clk);
            wdata = data;
            wstrb = strobe;
            wvalid = 1;
            @(posedge clk);
            while (!wready) @(posedge clk);
            @(negedge clk);
            wvalid = 0;
        end
    endtask

    task axi_write;
        input [C_S_AXI_ADDR_WIDTH-1:0] addr;
        input [31:0] data;
        input [3:0] strobe;
        input integer aw_delay, w_delay, response_delay;
        input [1:0] expected_resp;
        begin
            fork
                send_aw(addr, aw_delay);
                send_w(data, strobe, w_delay);
            join
            while (!bvalid) @(negedge clk);
            repeat (response_delay) @(negedge clk);
            check(bresp === expected_resp, "write response");
            bready = 1;
            @(negedge clk);
            bready = 0;
        end
    endtask

    task send_ar;
        input [C_S_AXI_ADDR_WIDTH-1:0] addr;
        begin
            @(negedge clk);
            araddr = addr;
            arvalid = 1;
            @(posedge clk);
            while (!arready) @(posedge clk);
            @(negedge clk);
            arvalid = 0;
        end
    endtask

    task axi_read;
        input [C_S_AXI_ADDR_WIDTH-1:0] addr;
        input integer response_delay;
        input [1:0] expected_resp;
        output [31:0] data;
        begin
            send_ar(addr);
            while (!rvalid) @(negedge clk);
            repeat (response_delay) @(negedge clk);
            check(rresp === expected_resp, "read response");
            data = rdata;
            rready = 1;
            @(negedge clk);
            rready = 0;
        end
    endtask

    task reset_design;
        begin
            @(negedge clk);
            reset_n = 0;
            awvalid = 0; wvalid = 0; bready = 0;
            arvalid = 0; rready = 0; external_trigger = 0;
            repeat (3) @(negedge clk);
            check(!running && !ready && !bvalid && !rvalid, "reset outputs");
            reset_n = 1;
            @(negedge clk);
        end
    endtask

    task load_kat;
        begin
            axi_write('h00, 'h00010203, 15, 0, 5, 0, 0);
            axi_write('h04, 'h04050607, 15, 5, 0, 0, 0);
            axi_write('h08, 'h08090a0b, 15, 0, 0, 0, 0);
            axi_write('h0c, 'h0c0d0e0f, 15, 1, 3, 0, 0);
            axi_write('h10, 'h00112233, 15, 0, 0, 0, 0);
            axi_write('h14, 'h44556677, 15, 0, 0, 0, 0);
            axi_write('h18, 'h8899aabb, 15, 0, 0, 0, 0);
            axi_write('h1c, 'hccddeeff, 15, 0, 0, 0, 0);
        end
    endtask

    task wait_result;
        integer poll;
        reg found;
        reg [31:0] status, word;
        reg [127:0] ciphertext;
        begin
            found = 0;
            begin : polling
                for (poll = 0; poll < 200; poll = poll + 1) begin
                    axi_read('h34, 0, 0, status);
                    if (status[2]) begin
                        found = 1;
                        disable polling;
                    end
                end
            end
            check(found, "DONE timeout");
            check(!running && ready, "ready after completion");
            axi_read('h20, 4, 0, word); ciphertext[127:96] = word;
            axi_read('h24, 0, 0, word); ciphertext[95:64] = word;
            axi_read('h28, 0, 0, word); ciphertext[63:32] = word;
            axi_read('h2c, 0, 0, word); ciphertext[31:0] = word;
            check(ciphertext === CT, "AXI AES known answer / word order");
            repeat (10) @(negedge clk);
            axi_read('h34, 0, 0, status);
            check(status[2], "DONE remains set after reads");
        end
    endtask

    // Monitor response stability at the sampling edge, including the final
    // stalled cycle immediately before the master raises READY.
    always @(posedge clk) begin
        if (!reset_n) begin
            b_stalled = 0;
            r_stalled = 0;
        end else begin
            if (b_stalled)
                check(bvalid && bresp === held_bresp, "B response stable under backpressure");
            if (r_stalled)
                check(rvalid && rdata === held_rdata && rresp === held_rresp,
                      "R response stable under backpressure");
            b_stalled = bvalid && !bready;
            r_stalled = rvalid && !rready;
            held_bresp = bresp;
            held_rresp = rresp;
            held_rdata = rdata;
        end
    end

    always @(negedge clk) begin
        if (!reset_n) begin
            was_running = 0;
            fill_cycles = 0;
            aes_cycles = 0;
        end else begin
            if (running && !was_running) begin
                starts = starts + 1;
                fill_cycles = 0;
                aes_cycles = 0;
            end
            if (dut.u_design.phase == 1) begin
                check(running, "o_running covers random fill");
                fill_cycles = fill_cycles + 1;
            end
            if (dut.u_design.core_busy) begin
                check(running, "o_running covers AES execution");
                aes_cycles = aes_cycles + 1;
            end
            if (was_running && !running) begin
                completions = completions + 1;
                check(fill_cycles == 258, "258 random fill cycles per operation");
                check(aes_cycles == 246, "246 AES cycles per operation");
            end
            was_running = running;
        end
    end

    initial begin
        #200000;
        $fatal(1, "AXI test timeout");
    end

    initial begin
        reset_design;
        axi_read('h34, 0, 0, value);
        check(value === 2, "initial STATUS");
        axi_write('h00, 'h11223344, 15, 0, 5, 6, 0);
        axi_write('h00, 'haabbccdd, 5, 5, 0, 0, 0);
        axi_read('h00, 6, 0, value);
        check(value === 'h11bb33dd, "byte strobes");
        axi_write('h00, 'hffffffff, 0, 0, 0, 0, 0);
        axi_read('h00, 0, 0, value);
        check(value === 'h11bb33dd, "zero strobe is a no-op");

        // Hold a second complete write request behind an unconsumed B response.
        fork
            send_aw('h08, 0);
            send_w('h11111111, 15, 0);
        join
        while (!bvalid) @(negedge clk);
        fork
            begin
                repeat (4) begin
                    @(negedge clk);
                    check(!awready && !wready, "write backpressure while B is pending");
                end
                bready = 1;
                @(negedge clk); bready = 0;
            end
            axi_write('h08, 'h22222222, 15, 0, 0, 4, 0);
        join
        axi_read('h08, 0, 0, value);
        check(value === 'h22222222, "second write survives B backpressure");

        // Repeated transfers with changing channel skew and response delays.
        for (idx = 0; idx < 12; idx = idx + 1) begin
            axi_write('h04, idx, 15, idx % 4, (idx + 2) % 4, idx % 3, 0);
            axi_read('h04, idx % 4, 0, value);
            check(value === idx, "repeated AXI transfers");
        end

        // Present a second AR while the first response is stalled. It must
        // remain unaccepted until the previous response has been consumed.
        send_ar('h00);
        check(rvalid && rdata === 'h11bb33dd, "first queued read response");
        @(negedge clk);
        araddr = 'h04; arvalid = 1;
        repeat (4) begin
            @(negedge clk);
            check(!arready, "no lost AR while R is stalled");
        end
        rready = 1;
        @(negedge clk);
        rready = 0;
        @(posedge clk);
        check(arready, "second AR accepted after first R");
        @(negedge clk);
        arvalid = 0;
        check(rvalid && rdata === 11, "second queued read response");
        rready = 1;
        @(negedge clk); rready = 0;

        axi_read('h01, 0, 2, value);
        axi_read('h40, 0, 2, value);
        check(value === 0, "invalid address does not alias KEY");
        axi_write('h20, 1, 15, 0, 0, 0, 2);
        axi_write('h01, 1, 15, 0, 0, 0, 2);
        axi_write('h40, 1, 15, 0, 0, 0, 2);
        axi_write('h30, 3, 15, 0, 0, 0, 2);
        axi_write('h30, 16, 15, 0, 0, 0, 2);
        check(starts == 0, "invalid commands never launch");
        axi_write('h30, 8, 1, 0, 0, 0, 0);
        axi_read('h34, 0, 0, value);
        check(value === 2, "clear REJECTED");

        // An external edge on a configuration-commit cycle is rejected; the
        // AXI write succeeds and must not launch with partially updated inputs.
        fork
            send_aw('h00, 0);
            send_w('h55667788, 15, 0);
        join
        external_trigger = 1;
        @(negedge clk);
        check(bvalid && bresp == 0 && !running, "AXI wins external/config collision");
        bready = 1;
        @(negedge clk); bready = 0; external_trigger = 0;
        axi_read('h00, 0, 0, value);
        check(value === 'h55667788, "configuration committed on trigger collision");
        axi_read('h34, 0, 0, value);
        check(value === (ENABLE_EXTERNAL_TRIGGER ? 10 : 2), "external collision rejection status");
        axi_write('h30, 8, 1, 0, 0, 0, 0);

        load_kat;
        axi_write('h38, 'h12345678, 15, 0, 0, 0, 0);
        axi_write('h3c, 'h9abcdef0, 15, 0, 0, 0, 0);
        axi_write('h30, 2, 1, 0, 0, 0, 0);
        check(dut.u_design.u_prng.state === 64'h123456789abcdef0, "explicit seed load");
        axi_write('h30, 1, 2, 0, 0, 0, 0);
        check(!running, "COMMAND honors byte strobes");
        axi_write('h30, 1, 1, 0, 0, 4, 0);
        check(running && !ready, "START launches and closes READY");
        axi_write('h30, 1, 1, 0, 0, 0, 2);
        axi_write('h30, 2, 1, 0, 0, 0, 2);
        axi_write('h00, 'hffffffff, 15, 0, 0, 0, 2);
        axi_read('h00, 0, 0, value);
        check(value === 'h00010203, "busy write preserves key");
        @(negedge clk); external_trigger = 1;
        @(negedge clk); external_trigger = 0;
        wait_result;
        check(starts == 1 && completions == 1, "busy requests do not queue or restart");
        axi_read('h34, 0, 0, value);
        check(value[3], "busy rejection is sticky");
        axi_write('h30, 12, 1, 0, 0, 0, 0);
        axi_read('h34, 0, 0, value);
        check(value === 2, "clear DONE and REJECTED");

        // Hold the external input high through an entire operation. Only its
        // rising edge may launch, and a disabled input must do nothing.
        before_starts = starts;
        @(negedge clk); external_trigger = 1;
        repeat (600) @(negedge clk);
        if (ENABLE_EXTERNAL_TRIGGER) begin
            check(starts == before_starts + 1, "one external edge launches exactly once");
            wait_result;
        end else begin
            check(starts == before_starts && !running, "disabled external trigger ignored");
        end
        external_trigger = 0;
        axi_write('h30, 1, 1, 0, 0, 0, 0);
        axi_read('h34, 0, 0, value);
        check(!value[2] && value[0], "new START clears old DONE");
        wait_result;

        // Reset during AES execution aborts the operation and clears results.
        axi_write('h30, 1, 1, 0, 0, 0, 0);
        repeat (300) @(negedge clk);
        check(running && dut.u_design.core_busy, "reset test reaches AES execution");
        reset_design;
        axi_read('h34, 0, 0, value); check(value === 2, "reset clears status");
        axi_read('h20, 0, 0, value); check(value === 0, "reset clears result");
        axi_read('h00, 0, 0, value); check(value === 0, "reset clears configuration");
        // Discard an address-only write and an unconsumed read response.
        send_aw('h00, 0);
        reset_design;
        axi_write('h04, 'h1234, 15, 4, 0, 0, 0);
        axi_read('h00, 0, 0, value); check(value === 0, "reset discards partial write");
        send_ar('h04);
        check(rvalid, "read pending before reset");
        reset_design;
        load_kat;
        axi_write('h30, 1, 1, 0, 0, 0, 0);
        wait_result;

        result_file = $fopen("test_result.txt", "w");
        if (result_file == 0) $fatal(1, "Cannot open test_result.txt");
        if (errors == 0) begin
            $display("PASS: AXI protocol, AES KAT, seed, running, external=%0d, reset", ENABLE_EXTERNAL_TRIGGER);
            $fdisplay(result_file, "PASS");
        end else begin
            $fdisplay(result_file, "FAIL");
        end
        $fclose(result_file);
        if (errors != 0) $fatal(1, "%0d AXI test failures", errors);
        $finish;
    end
endmodule
