// Behavioral model of the gtp_rx wizard core (simulation only)
//
// Same module name and ports as ip/gtp_rx/gtp_rx.v, so rx_cdr_top can be
// simulated without the encrypted GTPE2 model (whose reset behavior does not
// complete the wizard's RX reset sequence in simulation).
//
//  - PLL0 "locks" after 64 refclk cycles; UI = refclk period / 6.25 (660 Mbps @ 105.6 MHz)
//  - Ideal CDR: free-running sampler at the UI, phase pulled toward the
//    middle of the eye on every data transition (tracks ppm offsets)
//  - 20bit deserializer, RXDATA[0] = first received bit (GTP convention)
//  - RXUSRCLK = recovered bit clock / 20 (33 MHz)
//  - RX reset done ~2 us after PLL lock, re-run on soft_reset_rx_in
`timescale 1ps / 1fs
module gtp_rx (
    input  wire        soft_reset_tx_in,
    input  wire        soft_reset_rx_in,
    input  wire        dont_reset_on_data_error_in,
    input  wire        q0_clk1_gtrefclk_pad_n_in,
    input  wire        q0_clk1_gtrefclk_pad_p_in,
    output wire        gt0_tx_fsm_reset_done_out,
    output reg         gt0_rx_fsm_reset_done_out = 1'b0,
    input  wire        gt0_data_valid_in,
    output reg         gt0_rxusrclk_out = 1'b0,
    output wire        gt0_rxusrclk2_out,
    output wire        gt0_txusrclk_out,
    output wire        gt0_txusrclk2_out,
    input  wire [8:0]  gt0_drpaddr_in,
    input  wire [15:0] gt0_drpdi_in,
    output wire [15:0] gt0_drpdo_out,
    input  wire        gt0_drpen_in,
    output wire        gt0_drprdy_out,
    input  wire        gt0_drpwe_in,
    input  wire        gt0_eyescanreset_in,
    input  wire        gt0_rxuserrdy_in,
    output wire        gt0_eyescandataerror_out,
    input  wire        gt0_eyescantrigger_in,
    output reg  [19:0] gt0_rxdata_out = 20'd0,
    input  wire        gt0_gtprxn_in,
    input  wire        gt0_gtprxp_in,
    output wire [14:0] gt0_dmonitorout_out,
    input  wire        gt0_rxlpmhfhold_in,
    input  wire        gt0_rxlpmlfhold_in,
    output wire        gt0_rxoutclkfabric_out,
    input  wire        gt0_gtrxreset_in,
    input  wire        gt0_rxlpmreset_in,
    input  wire        gt0_rxpolarity_in,
    output wire        gt0_rxresetdone_out,
    input  wire        gt0_gttxreset_in,
    input  wire        gt0_txuserrdy_in,
    input  wire [19:0] gt0_txdata_in,
    output wire        gt0_gtptxn_out,
    output wire        gt0_gtptxp_out,
    output wire        gt0_txoutclkfabric_out,
    output wire        gt0_txoutclkpcs_out,
    output wire        gt0_txresetdone_out,
    output wire        gt0_pll0reset_out,
    output wire        gt0_pll0outclk_out,
    output wire        gt0_pll0outrefclk_out,
    output reg         gt0_pll0lock_out = 1'b0,
    output wire        gt0_pll0refclklost_out,
    output wire        gt0_pll1outclk_out,
    output wire        gt0_pll1outrefclk_out,
    input  wire        sysclk_in
);
    parameter real    CDR_GAIN      = 0.25;   // phase correction per transition (fraction of error)
    parameter integer RESET_DONE_US = 2;

    assign gt0_rxusrclk2_out        = gt0_rxusrclk_out;
    assign gt0_rxresetdone_out      = gt0_rx_fsm_reset_done_out;
    assign gt0_tx_fsm_reset_done_out = 1'b0;
    assign gt0_drpdo_out            = 16'd0;
    assign gt0_drprdy_out           = 1'b0;
    assign gt0_eyescandataerror_out = 1'b0;
    assign gt0_dmonitorout_out      = 15'd0;
    assign gt0_rxoutclkfabric_out   = q0_clk1_gtrefclk_pad_p_in;
    assign gt0_pll0reset_out        = 1'b0;
    assign gt0_pll0outclk_out       = 1'b0;
    assign gt0_pll0outrefclk_out    = q0_clk1_gtrefclk_pad_p_in;
    assign gt0_pll1outclk_out       = 1'b0;
    assign gt0_pll1outrefclk_out    = 1'b0;
    // TX is enabled in the wizard only to get PLL0RESET wired; unused here
    assign gt0_txusrclk_out         = 1'b0;
    assign gt0_txusrclk2_out        = 1'b0;
    assign gt0_gtptxp_out           = 1'b0;
    assign gt0_gtptxn_out           = 1'b1;
    assign gt0_txoutclkfabric_out   = 1'b0;
    assign gt0_txoutclkpcs_out      = 1'b0;
    assign gt0_txresetdone_out      = 1'b0;

    // ------------------------------------------------------------------
    // Reference clock: measure period, PLL lock, refclk lost
    // ------------------------------------------------------------------
    real    t_ref_prev = -1.0;
    real    refclk_period = 0.0;
    integer ref_cnt = 0;
    always @(posedge q0_clk1_gtrefclk_pad_p_in) begin
        if (t_ref_prev >= 0.0) refclk_period = $realtime - t_ref_prev;
        t_ref_prev = $realtime;
        if (ref_cnt < 64) ref_cnt = ref_cnt + 1;
        else              gt0_pll0lock_out <= 1'b1;
    end
    assign gt0_pll0refclklost_out = (ref_cnt < 2);

    real ui;   // ps
    always @* ui = refclk_period / 6.25;

    // ------------------------------------------------------------------
    // RX reset FSM (simplified)
    // ------------------------------------------------------------------
    initial begin
        forever begin
            gt0_rx_fsm_reset_done_out = 1'b0;
            wait (gt0_pll0lock_out === 1'b1 && soft_reset_rx_in === 1'b0);
            #(RESET_DONE_US * 1_000_000.0);
            if (soft_reset_rx_in === 1'b0) begin
                gt0_rx_fsm_reset_done_out = 1'b1;
                wait (soft_reset_rx_in === 1'b1);
            end
        end
    end

    // ------------------------------------------------------------------
    // Ideal CDR + 20bit deserializer
    // ------------------------------------------------------------------
    wire rx_in = (gt0_gtprxp_in ^ gt0_rxpolarity_in);

    real t_edge = 0.0;
    always @(gt0_gtprxp_in) t_edge = $realtime;

    real    t_s, ideal, err;
    integer k, bitcnt;
    reg [19:0] shreg, word_buf;

    initial begin
        bitcnt = 0;
        shreg  = 20'd0;
        wait (gt0_pll0lock_out === 1'b1);
        t_s = $realtime + ui / 2.0;
        forever begin
            #(t_s - $realtime);
            // sample one bit
            shreg  = {rx_in, shreg[19:1]};      // first bit ends up in [0]
            bitcnt = bitcnt + 1;
            // RXDATA changes on the falling edge of RXUSRCLK (stable at rising edge)
            if (bitcnt == 10) begin
                gt0_rxusrclk_out = 1'b0;
                gt0_rxdata_out   = word_buf;
            end
            if (bitcnt == 20) begin
                bitcnt   = 0;
                word_buf = shreg;
                gt0_rxusrclk_out = 1'b1;
            end
            // phase correction toward the eye center of the last transition
            k     = $rtoi((t_s - t_edge - ui / 2.0) / ui + 0.5);
            ideal = t_edge + ui / 2.0 + k * ui;
            err   = t_s - ideal;
            t_s   = t_s + ui - CDR_GAIN * err;
        end
    end

endmodule
