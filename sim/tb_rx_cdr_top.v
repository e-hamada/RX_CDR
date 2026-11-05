// System-level testbench for rx_cdr_top
//  The GTP wizard core is replaced by sim/gtp_rx_bfm.v (behavioral CDR).
//  Run: sim/run_sim.sh  (see the script for parameter overrides)
//
//  Pseudo ASIC: 660 Mbps 64b66b stream
//    - sync header 01 (data) / 10 (control), not scrambled
//      10 is sent when counter[2:0] == 0, so the TB knows each word's header from its value
//    - payload = 64bit counter, scrambled with x^58 + x^39 + 1 (IEEE 802.3 Cl.49)
//    - bit order: header[0], header[1], payload[63] ... payload[0] (MSB first)
//    - SCR_ORDER 0: scrambled in transmit order, 1: scrambled from payload bit0 to bit63
//  Sequence:
//    1. wait for GTP RX reset FSM done (CDR locked)
//    2. wait for the on-chip 64b66b block lock (automatic slip)
//    3. descramble payload in the testbench and check that the counter increments
//    4. check on-chip monitor (hdr_bad_per1024 == 0, LED4/LED5)
//       and the on-chip descrambler output (dsc_byte7..0 = counter, increments)
//    5. measure RXUSRCLK and 10 MHz output periods
//    6. EventDataGenerator output (tcp_tx_wr / tcp_tx_data, SiTCP replaced by sim/network_stub.v):
//       9 bytes per event = {flag, trigger, Timestamp[5:0]}, data[63:56] ... data[7:0]
//       - data = counter values selected by HDR_SEL (header_sel), in order
//       - Timestamp increments by 1 (mod 64), flag = 1 marks dropped words (almost_full)
//       - Trigger is driven high for events N_EVT/4 .. N_EVT/2 and must appear as one run
`timescale 1ps / 1fs
module tb_rx_cdr_top;

    // ------------------------------------------------------------------
    // Parameters
    // ------------------------------------------------------------------
    parameter real    PPM      = 0.0;    // data rate offset vs refclk [ppm] (+ = faster data)
    parameter integer SWAP_PN  = 0;      // 1: swap P/N of serial input (tests RXPOLARITY)
    parameter integer N_CHECK  = 300;    // number of 66bit words checked after alignment
    parameter integer SCR_ORDER = 0;     // ASIC scrambler order (also sets DUT DSC_SCR_ORDER)
    parameter integer HDR_SEL  = 0;      // header_sel: 0 = valid(01), 1 = unvalid(10), 2 = both
    parameter integer N_EVT    = 200;    // number of EventDataGenerator events checked

    localparam real UI_PS       = 1.0e6 / 660.0 / (1.0 + PPM * 1.0e-6); // 1515.15 ps
    localparam real REFCLK_HALF = 1.0e6 / 105.6 / 2.0;                 // 4734.85 ps
    localparam real OSC_HALF    = 5000.0;                              // 100 MHz

    // ------------------------------------------------------------------
    // Clocks / DUT
    // ------------------------------------------------------------------
    reg osc    = 1'b0;
    reg refclk = 1'b0;
    reg sdata  = 1'b0;
    reg trigger = 1'b0;
    always #(OSC_HALF)    osc    = ~osc;
    always #(REFCLK_HALF) refclk = ~refclk;

    wire       clk10_out;
    wire [7:0] led;
    wire       rxp = SWAP_PN ? ~sdata :  sdata;
    wire       rxn = SWAP_PN ?  sdata : ~sdata;

    rx_cdr_top #(.DSC_SCR_ORDER(SCR_ORDER)) dut (
        .osc        (osc),
        .cpu_resetn (1'b1),
        .refclk_p   (refclk),
        .refclk_n   (~refclk),
        .rxp        (rxp),
        .rxn        (rxn),
        .clk10_out  (clk10_out),
        .led        (led),
        .Trigger    (trigger),
        .txp(), .txn(),
        .ETH_MDC(), .ETH_MDIO(), .ETH_RST(),
        .ETH_RXD(4'd0), .ETH_RXDV(1'b0), .ETH_RXCLK(1'b0),
        .ETH_GTXCLK(), .ETH_TXEN(), .ETH_TXD()
    );

    // ------------------------------------------------------------------
    // Pseudo ASIC transmitter
    // ------------------------------------------------------------------
    reg [63:0] tx_cnt = 64'h0123_4567_0000_0000;
    reg [57:0] tx_scr = {58{1'b1}};
    reg [1:0]  tx_hdr;
    reg [63:0] tx_word;   // scrambled payload, bit63 is sent first
    reg        s;
    integer    i;

    // header sent with counter value c (tx_hdr[0] is sent first)
    function [1:0] tx_hdr_of(input [63:0] c);
        tx_hdr_of = (c[2:0] == 3'd0) ? 2'b10 : 2'b01;
    endfunction

    task send_bit(input b);
        begin
            sdata = b;
            #(UI_PS);
        end
    endtask

    initial begin
        #(100.0 * UI_PS);
        forever begin
            tx_hdr = tx_hdr_of(tx_cnt);
            send_bit(tx_hdr[0]);
            send_bit(tx_hdr[1]);
            for (i = 0; i < 64; i = i + 1) begin
                if (SCR_ORDER == 0) begin           // transmit order: bit63 first
                    s = tx_cnt[63 - i] ^ tx_scr[38] ^ tx_scr[57];
                    tx_word[63 - i] = s;
                end else begin                      // word order: bit0 first
                    s = tx_cnt[i] ^ tx_scr[38] ^ tx_scr[57];
                    tx_word[i] = s;
                end
                tx_scr = {tx_scr[56:0], s};
            end
            for (i = 63; i >= 0; i = i - 1)
                send_bit(tx_word[i]);
            tx_cnt = tx_cnt + 64'd1;
        end
    end

    // ------------------------------------------------------------------
    // Helpers
    // ------------------------------------------------------------------
    task get_word(output [65:0] w);
        begin
            @(posedge dut.rxusrclk2);
            while (!dut.word66_valid) @(posedge dut.rxusrclk2);
            w = dut.word66;
        end
    endtask

    integer auto_slips = 0;
    always @(posedge dut.rxusrclk2)
        if (dut.auto_slip === 1'b1) auto_slips = auto_slips + 1;

    // p = word66[65:2] (p[0] first received = payload bit63); returns the payload value
    reg [57:0] rx_scr = 58'd0;
    function [63:0] descramble(input [63:0] p);
        integer k, j;
        reg     r;
        begin
            for (k = 0; k < 64; k = k + 1) begin
                j              = (SCR_ORDER == 0) ? (63 - k) : k;   // payload bit index
                r              = p[63 - j];
                descramble[j]  = r ^ rx_scr[38] ^ rx_scr[57];
                rx_scr         = {rx_scr[56:0], r};
            end
        end
    endfunction

    // on-chip descrambler output
    wire [63:0] dsc_word = {dut.dsc_byte7, dut.dsc_byte6, dut.dsc_byte5, dut.dsc_byte4,
                            dut.dsc_byte3, dut.dsc_byte2, dut.dsc_byte1, dut.dsc_byte0};
    reg  [63:0] dsc_prev;
    integer     dsc_n = 0, dsc_err = 0;
    always @(posedge dut.rxusrclk2)
        if (dut.dsc_valid === 1'b1) begin
            if (dsc_n > 0 && dsc_word !== dsc_prev + 64'd1) begin
                dsc_err = dsc_err + 1;
                if (dsc_err <= 5)
                    $display("[%0t ps]   on-chip descrambler error: got %h expected %h", $time, dsc_word, dsc_prev + 64'd1);
            end
            dsc_prev = dsc_word;
            dsc_n    = dsc_n + 1;
        end

    // ------------------------------------------------------------------
    // EventDataGenerator output check
    // ------------------------------------------------------------------
    // header as seen by rx_cdr_top: header_64b66b = {dsc_hdr[0], dsc_hdr[1]}
    function selected(input [63:0] c);
        reg [1:0] h, h64;
        begin
            h   = tx_hdr_of(c);
            h64 = {h[0], h[1]};
            selected = (HDR_SEL == 0) ? (h64 == 2'b01) :
                       (HDR_SEL == 1) ? (h64 == 2'b10) :
                       (HDR_SEL == 2) ? (h64 == 2'b01 || h64 == 2'b10) : 1'b0;
        end
    endfunction

    reg  [7:0]  ev_b [0:8];
    reg  [63:0] ev_data, ev_prev, ev_exp;
    reg  [5:0]  ev_ts_prev;
    reg         ev_trig_prev = 1'b0;
    integer     ev_i = 0, ev_n = 0, ev_err = 0, ev_ts_err = 0;
    integer     ev_flag_n = 0, ev_drop = 0, ev_trig_n = 0, ev_trig_runs = 0;

    always @(posedge dut.SYSCLK)
        if (dut.tcp_tx_wr === 1'b1) begin
            ev_b[ev_i] = dut.tcp_tx_data;
            ev_i = ev_i + 1;
            if (ev_i == 9) begin
                ev_i    = 0;
                ev_data = {ev_b[1], ev_b[2], ev_b[3], ev_b[4], ev_b[5], ev_b[6], ev_b[7], ev_b[8]};
                if (ev_n < 5)
                    $display("[%0t ps]   event %0d: flag=%b trig=%b ts=%0d data=%h", $time, ev_n,
                             ev_b[0][7], ev_b[0][6], ev_b[0][5:0], ev_data);
                if (!selected(ev_data)) begin
                    ev_err = ev_err + 1;
                    if (ev_err <= 5)
                        $display("[%0t ps]   event error: data %h is not selected by HDR_SEL=%0d", $time, ev_data, HDR_SEL);
                end
                if (ev_n > 0) begin
                    ev_exp = ev_prev + 64'd1;
                    while (!selected(ev_exp)) ev_exp = ev_exp + 64'd1;
                    if (ev_b[0][7]) begin
                        // words were dropped (Data_FIFO almost_full): data may skip ahead
                        ev_flag_n = ev_flag_n + 1;
                        if (ev_data <= ev_prev) begin
                            ev_err = ev_err + 1;
                            if (ev_err <= 5)
                                $display("[%0t ps]   event error: got %h after %h (flag=1)", $time, ev_data, ev_prev);
                        end else
                            while (ev_exp < ev_data) begin
                                ev_drop = ev_drop + 1;
                                ev_exp  = ev_exp + 64'd1;
                                while (!selected(ev_exp)) ev_exp = ev_exp + 64'd1;
                            end
                    end else begin
                        if (ev_data !== ev_exp) begin
                            ev_err = ev_err + 1;
                            if (ev_err <= 5)
                                $display("[%0t ps]   event error: got %h expected %h", $time, ev_data, ev_exp);
                        end
                        if (ev_b[0][5:0] !== ev_ts_prev + 6'd1) begin
                            ev_ts_err = ev_ts_err + 1;
                            if (ev_ts_err <= 5)
                                $display("[%0t ps]   timestamp error: got %0d expected %0d", $time,
                                         ev_b[0][5:0], ev_ts_prev + 6'd1);
                        end
                    end
                end
                if (ev_b[0][6]) ev_trig_n = ev_trig_n + 1;
                if (ev_b[0][6] && !ev_trig_prev) ev_trig_runs = ev_trig_runs + 1;
                ev_trig_prev = ev_b[0][6];
                ev_prev    = ev_data;
                ev_ts_prev = ev_b[0][5:0];
                ev_n       = ev_n + 1;
                // Trigger input pattern (asynchronous to SYSCLK)
                if (ev_n == N_EVT / 4) #(3_141) trigger = 1'b1;
                if (ev_n == N_EVT / 2) #(2_718) trigger = 1'b0;
            end
        end

    // ------------------------------------------------------------------
    // Main sequence
    // ------------------------------------------------------------------
    reg  [65:0] w;
    reg  [63:0] payload, prev_payload;
    integer     n, errors, hdr_err;
    real        t0, t1;

    initial begin
        errors  = 0;
        force dut.vio_slip = 1'b0;
        force dut.header_sel    = HDR_SEL;
        if (SWAP_PN) force dut.vio_rxpolarity = 1'b1;

        $display("[%0t ps] TB start: UI=%0.3f ps, PPM=%0.1f, SWAP_PN=%0d", $time, UI_PS, PPM, SWAP_PN);

        // 1. GTP reset / CDR lock
        wait (dut.pll0lock === 1'b1);
        $display("[%0t ps] PLL0 locked", $time);
        wait (dut.rx_fsm_reset_done === 1'b1);
        $display("[%0t ps] RX reset FSM done (CDR locked)", $time);

        // 2. automatic block lock
        fork : wait_lock
            begin
                wait (dut.block_lock === 1'b1);
                disable wait_lock;
            end
            begin
                #(200_000_000);  // 200 us
                $display("[%0t ps] FAIL: no block lock after %0d auto slips", $time, auto_slips);
                $finish;
            end
        join
        $display("[%0t ps] block lock after %0d auto slips", $time, auto_slips);

        // 3. payload check
        hdr_err = 0;
        get_word(w); payload = descramble(w[65:2]);   // descrambler self-sync
        get_word(w); prev_payload = descramble(w[65:2]);
        for (n = 0; n < N_CHECK; n = n + 1) begin
            get_word(w);
            payload = descramble(w[65:2]);
            if (w[0] == w[1]) hdr_err = hdr_err + 1;
            if (payload !== prev_payload + 64'd1) begin
                errors = errors + 1;
                if (errors <= 5)
                    $display("[%0t ps]   payload error: got %h expected %h", $time, payload, prev_payload + 64'd1);
            end
            prev_payload = payload;
        end
        $display("[%0t ps] checked %0d words: payload errors=%0d header errors=%0d, last counter=%h",
                 $time, N_CHECK, errors, hdr_err, prev_payload);
        errors = errors + hdr_err;

        // 4. on-chip monitor (needs 1024 words after alignment)
        fork : wait_mon
            begin
                wait (dut.hdr_bad_per1024 == 11'd0);
                $display("[%0t ps] on-chip monitor: hdr_bad_per1024 = 0 (LED4 = %b)", $time, led[4]);
                disable wait_mon;
            end
            begin
                #(300_000_000);  // 300 us
                $display("[%0t ps] FAIL: hdr_bad_per1024 = %0d (not 0)", $time, dut.hdr_bad_per1024);
                errors = errors + 1;
                disable wait_mon;
            end
        join

        // 5. clocks
        @(posedge dut.rxusrclk2); t0 = $realtime;
        repeat (33) @(posedge dut.rxusrclk2); t1 = $realtime;
        $display("[%0t ps] RXUSRCLK period = %0.3f ns (expect 30.303)", $time, (t1 - t0) / 33.0 / 1000.0);

        wait (dut.mmcm_locked === 1'b1);
        @(posedge clk10_out); t0 = $realtime;
        repeat (10) @(posedge clk10_out); t1 = $realtime;
        $display("[%0t ps] clk10_out period  = %0.3f ns (expect 100.000)", $time, (t1 - t0) / 10.0 / 1000.0);
        if ((t1 - t0) / 10.0 < 99_000.0 || (t1 - t0) / 10.0 > 101_000.0) errors = errors + 1;

        $display("[%0t ps] on-chip descrambler: %0d words, errors=%0d, last = %h (bytes 7..0)",
                 $time, dsc_n, dsc_err, dsc_prev);
        if (dsc_n < N_CHECK || dsc_err != 0) begin
            $display("[%0t ps] FAIL: on-chip descrambler output", $time);
            errors = errors + 1;
        end
        if (dut.block_lock !== 1'b1 || led[5] !== 1'b1 || led[4] !== 1'b1) begin
            $display("[%0t ps] FAIL: block lock lost or LED4/LED5 off", $time);
            errors = errors + 1;
        end
        // 6. EventDataGenerator output
        fork : wait_evt
            begin
                wait (ev_n >= N_EVT);
                disable wait_evt;
            end
            begin
                #(1_500_000_000);  // 1.5 ms
                disable wait_evt;
            end
        join
        $display("[%0t ps] EventDataGenerator: HDR_SEL=%0d events=%0d data errors=%0d timestamp errors=%0d",
                 $time, HDR_SEL, ev_n, ev_err, ev_ts_err);
        $display("[%0t ps]   flag=1 events=%0d dropped words=%0d, trigger events=%0d in %0d run(s), last data=%h",
                 $time, ev_flag_n, ev_drop, ev_trig_n, ev_trig_runs, ev_prev);
        if (ev_n < N_EVT || ev_err != 0 || ev_ts_err != 0) begin
            $display("[%0t ps] FAIL: EventDataGenerator output", $time);
            errors = errors + 1;
        end
        if (ev_trig_runs != 1 || ev_trig_n == 0) begin
            $display("[%0t ps] FAIL: trigger bit (expected one run of trigger=1 events)", $time);
            errors = errors + 1;
        end

        $display("[%0t ps] LED = %b, auto slips total = %0d", $time, led, auto_slips);
        if (errors == 0) $display("*** TEST PASSED ***");
        else             $display("*** TEST FAILED (errors=%0d) ***", errors);
        $finish;
    end

    // Watchdog
    initial begin
        #(3_000_000_000.0);  // 3 ms
        $display("[%0t ps] FAIL: watchdog timeout (pll0lock=%b rx_fsm_reset_done=%b)",
                 $time, dut.pll0lock, dut.rx_fsm_reset_done);
        $finish;
    end

    initial begin
        force dut.tcp_tx_full = 0;
        force dut.tcp_close_req = 0;
        force dut.tcp_open_ack = 1;
        force dut.rbcp_addr = 0;
        force dut.rbcp_wd = 0;
        force dut.rbcp_we = 0;
        force dut.rbcp_rd = 0;
        force dut.rbcp_re = 0;
        force dut.rbcp_ack = 0;
        force dut.rbcp_act = 0;
        
        
    end

endmodule
