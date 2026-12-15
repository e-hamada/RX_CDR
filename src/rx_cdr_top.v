// RX CDR test firmware for Nexys Video + FMC (DP0_M2C -> GTPE2_CHANNEL_X0Y7)
//  - 660 Mbps, REFCLK = GBTCLK0_M2C (MGTREFCLK1_216) 105.6 MHz
//  - RXUSRCLK = recovered clock / 20 = 33 MHz
//  - 20bit -> 66bit gearbox, 66bit boundary found by 64b66b block lock
//    (manual slip via VIO is still available)
//  - 10 MHz clock derived from recovered clock (MMCM 33 MHz x30 /99) -> Pmod JA1
`timescale 1ns / 1ps
module rx_cdr_top #(
    parameter integer DSC_SCR_ORDER = 0   // descrambler bit order, see descrambler_64.v
) (
    input  wire       osc,             // 100 MHz (R4)
    input  wire       cpu_resetn,      // CPU_RESET button, active low
    input  wire       refclk_p,        // GBTCLK0_M2C
    input  wire       refclk_n,
    input  wire       rxp,             // DP0_M2C
    input  wire       rxn,
    output wire       txp,             // DP0_C2M (TX unused, data tied to 0)
    output wire       txn,
    output wire       clk10_out,       // Pmod JA1
    output wire [7:0] led,
    input  wire       Trigger,
//Network
        output          ETH_MDC,
        inout           ETH_MDIO,
        output          ETH_RST,
        input [3:0]     ETH_RXD,
        input           ETH_RXDV,
        output          ETH_GTXCLK,
        output          ETH_TXEN,
        output [3:0]    ETH_TXD,
        input           ETH_RXCLK    
);
    // ------------------------------------------------------------------
    // osc domain reset
    // ------------------------------------------------------------------
    wire osc_bufg;
    BUFG osc_bufg_i (.I(osc), .O(osc_bufg));

    // 50 MHz for gtp_rx sysclk_in (wizard DRP/system clock = 50 MHz)
    wire clk50_mmcm, clk50_fb, clk50_locked, clk50;
    MMCME2_BASE #(
        .CLKIN1_PERIOD    (10.0),
        .DIVCLK_DIVIDE    (1),
        .CLKFBOUT_MULT_F  (10.0),     // VCO 1000 MHz
        .CLKOUT0_DIVIDE_F (20.0)      // 50 MHz
    ) mmcm_clk50_i (
        .CLKIN1   (osc_bufg),
        .CLKFBIN  (clk50_fb),
        .CLKFBOUT (clk50_fb),
        .CLKFBOUTB(),
        .CLKOUT0  (clk50_mmcm),
        .CLKOUT0B (), .CLKOUT1 (), .CLKOUT1B(), .CLKOUT2 (), .CLKOUT2B(),
        .CLKOUT3  (), .CLKOUT3B(), .CLKOUT4 (), .CLKOUT5 (), .CLKOUT6 (),
        .LOCKED   (clk50_locked),
        .PWRDWN   (1'b0),
        .RST      (1'b0)
    );
    BUFG clk50_bufg_i (.I(clk50_mmcm), .O(clk50));

    (* ASYNC_REG = "TRUE" *) reg [2:0] cpu_rst_sync = 3'b111;
    always @(posedge osc_bufg) cpu_rst_sync <= {cpu_rst_sync[1:0], ~cpu_resetn};
    wire cpu_rst = cpu_rst_sync[2];

    wire vio_soft_reset;
    wire vio_rxpolarity;
    wire vio_slip;

//*******************************************************************************
//                               Network
//*******************************************************************************     
    wire           tcp_tx_full    ;
    wire           tcp_tx_wr      ;
    wire   [7:0]   tcp_tx_data    ;
    wire           sitcp_rst      ;
    wire           tcp_close_req  ;
    wire           tcp_open_ack   ;
    wire   [31:0]  rbcp_addr      ;
    wire   [7:0]   rbcp_wd        ;
    wire           rbcp_we        ;
    wire   [7:0]   rbcp_rd        ;
    wire           rbcp_re        ;
    wire           rbcp_ack       ;
    wire           rbcp_act       ;

    wire SYSCLK;
    wire SYSCLK_rst;   

    Network Network(
        .RST(SYSCLK_rst),
        .SYSCLK(SYSCLK),        
        .ETH_MDC(ETH_MDC),
        .ETH_MDIO(ETH_MDIO),
        .ETH_RST(ETH_RST),
        .ETH_RXD(ETH_RXD[3:0]),
        .ETH_RXDV(ETH_RXDV),
        .ETH_GTXCLK(ETH_GTXCLK),
        .ETH_TXEN(ETH_TXEN),
        .ETH_TXD(ETH_TXD[3:0]),
        .ETH_RXCLK(ETH_RXCLK), 
        .tcp_tx_full(tcp_tx_full),
        .tcp_tx_wr(tcp_tx_wr),
        .tcp_tx_data(tcp_tx_data[7:0]),
        .tcp_close_req(tcp_close_req),
        .tcp_open_ack(tcp_open_ack),
        .rbcp_addr(rbcp_addr[31:0]),
        .rbcp_wd(rbcp_wd[7:0]),
        .rbcp_we(rbcp_we),
        .rbcp_rd(rbcp_rd[7:0]),
        .rbcp_re(rbcp_re),
        .rbcp_ack(rbcp_ack),
        .rbcp_act(rbcp_act),
        .SiTCP_IP_ADDR_OUT()
    );

//*******************************************************************************
//                               Control
//*******************************************************************************        

    wire        TX_cont_start;
    wire [7:0]  num_ASD;
    wire [2:0]  SSB_TX;
    wire [2:0]  SSB_AC;
    wire [2047:0] TX_data;
    wire [6*8-1:0] SPI_write_data;

    wire        SyncHeader_sel;

    wire [9:0] Trigger_Delay;
    wire [9:0] Window_Size;

    Control Control(
        .SYSCLK(SYSCLK),
        .RST                (SYS_RST           ),  // in  : System reset (Asynchronous)
        .RBCP_ACT           (rbcp_act                 ),  // in : RBCP active
        .RBCP_ADDR          (rbcp_addr[31:0]          ),  // in : Address[31:0]
        .RBCP_WD            (rbcp_wd[7:0]             ),  // in : Data[7:0]
        .RBCP_WE            (rbcp_we                  ),  // in : Write enable
        .RBCP_RE            (rbcp_re                  ),  // in : Read enable
        .RBCP_ACK           (rbcp_ack                 ),  // out  : Access acknowledge
        .RBCP_RD            (rbcp_rd[7:0]             ),  // out  : Read data[7:0]
        .DataOn             (                   ),
        .TX_cont_start      (TX_cont_start            ),
        .num_ASD            (num_ASD[7:0]             ),
        .SSB_TX             (SSB_TX[2:0]              ),
        .SSB_AC             (SSB_AC[2:0]              ),
        .TX_data            (TX_data[2047:0]           ),
        .SPI_write_data     (SPI_write_data[6*8-1:0]  ),
        .SyncHeader_sel     (SyncHeader_sel           ),
        .AFE_RST            (AFE_RST                  ),
        .TPIN               (TPIN                     ),
        .Trigger_Delay      (Trigger_Delay            ),
        .Window_Size        (Window_Size              )

    );



    // ------------------------------------------------------------------
    // GTP (wizard core with shared logic)
    // ------------------------------------------------------------------
    wire        rxusrclk;
    wire        rxusrclk2;
    wire [19:0] rxdata;
    wire        tx_fsm_reset_done;
    wire        rx_fsm_reset_done;
    wire        rxresetdone;
    wire        pll0lock;
    wire        pll0refclklost;
    wire        rxpolarity_rx;

    // PLL0 reset is issued by the TX FSM when TX shares PLL0, so reset both sides together
    wire gt_soft_reset = cpu_rst | vio_soft_reset | ~clk50_locked;

    gtp_rx gtp_rx_i (
        .soft_reset_tx_in            (gt_soft_reset),
        .soft_reset_rx_in            (gt_soft_reset),
        .dont_reset_on_data_error_in (1'b1),
        .q0_clk1_gtrefclk_pad_n_in   (refclk_n),
        .q0_clk1_gtrefclk_pad_p_in   (refclk_p),
        .gt0_tx_fsm_reset_done_out   (tx_fsm_reset_done),
        .gt0_rx_fsm_reset_done_out   (rx_fsm_reset_done),
        .gt0_data_valid_in           (1'b1),
        .gt0_rxusrclk_out            (rxusrclk),
        .gt0_rxusrclk2_out           (rxusrclk2),
        .gt0_txusrclk_out            (),
        .gt0_txusrclk2_out           (),
        .gt0_drpaddr_in              (9'd0),
        .gt0_drpdi_in                (16'd0),
        .gt0_drpdo_out               (),
        .gt0_drpen_in                (1'b0),
        .gt0_drprdy_out              (),
        .gt0_drpwe_in                (1'b0),
        .gt0_eyescanreset_in         (1'b0),
        .gt0_rxuserrdy_in            (1'b0),
        .gt0_eyescandataerror_out    (),
        .gt0_eyescantrigger_in       (1'b0),
        .gt0_rxdata_out              (rxdata),
        .gt0_gtprxn_in               (rxn),
        .gt0_gtprxp_in               (rxp),
        .gt0_dmonitorout_out         (),
        .gt0_rxlpmhfhold_in          (1'b0),
        .gt0_rxlpmlfhold_in          (1'b0),
        .gt0_rxoutclkfabric_out      (),
        .gt0_gtrxreset_in            (1'b0),
        .gt0_rxlpmreset_in           (1'b0),
        .gt0_rxpolarity_in           (rxpolarity_rx),
        .gt0_rxresetdone_out         (rxresetdone),
        .gt0_gttxreset_in            (1'b0),
        .gt0_txuserrdy_in            (1'b0),
        .gt0_txdata_in               (20'd0),
        .gt0_gtptxn_out              (txn),
        .gt0_gtptxp_out              (txp),
        .gt0_txoutclkfabric_out      (),
        .gt0_txoutclkpcs_out         (),
        .gt0_txresetdone_out         (),
        .gt0_pll0reset_out           (),
        .gt0_pll0outclk_out          (),
        .gt0_pll0outrefclk_out       (),
        .gt0_pll0lock_out            (pll0lock),
        .gt0_pll0refclklost_out      (pll0refclklost),
        .gt0_pll1outclk_out          (),
        .gt0_pll1outrefclk_out       (),
        .sysclk_in                   (clk50)
    );

    // ------------------------------------------------------------------
    // rxusrclk domain
    // ------------------------------------------------------------------
    (* ASYNC_REG = "TRUE" *) reg [2:0] rx_rst_sync = 3'b111;
    always @(posedge rxusrclk2 or negedge rx_fsm_reset_done)
        if (!rx_fsm_reset_done) rx_rst_sync <= 3'b111;
        else                    rx_rst_sync <= {rx_rst_sync[1:0], 1'b0};
    wire rx_rst = rx_rst_sync[2];

    (* ASYNC_REG = "TRUE" *) reg [1:0] pol_sync  = 2'b00;
    (* ASYNC_REG = "TRUE" *) reg [2:0] slip_sync = 3'b000;
    always @(posedge rxusrclk2) begin
        pol_sync  <= {pol_sync[0], vio_rxpolarity};
        slip_sync <= {slip_sync[1:0], vio_slip};
    end
    assign rxpolarity_rx = pol_sync[1];
    wire slip_pulse = slip_sync[1] & ~slip_sync[2];

    wire [65:0] word66;
    wire        word66_valid;
    wire        auto_slip;
    wire        block_lock;
    gearbox_20to66 gearbox_i (
        .clk        (rxusrclk2),
        .rst        (rx_rst),
        .din        (rxdata),
        .slip       (slip_pulse | auto_slip),
        .dout       (word66),
        .dout_valid (word66_valid)
    );

    block_lock_66 block_lock_i (
        .clk        (rxusrclk2),
        .rst        (rx_rst),
        .valid      (word66_valid),
        .hdr        (word66[1:0]),
        .slip       (auto_slip),
        .block_lock (block_lock)
    );

    // 64b66b sync header check (01 or 10 is valid). Monitoring only.
    wire hdr_ok = word66[0] ^ word66[1];
    reg  [9:0]  hdr_word_cnt = 10'd0;
    reg  [10:0] hdr_bad_acc  = 11'd0;
    reg  [10:0] hdr_bad_per1024 = 11'd0;   // bad headers per 1024 words
    always @(posedge rxusrclk2) begin
        if (rx_rst) begin
            hdr_word_cnt    <= 10'd0;
            hdr_bad_acc     <= 11'd0;
            hdr_bad_per1024 <= 11'd1024;
        end else if (word66_valid) begin
            hdr_word_cnt <= hdr_word_cnt + 10'd1;
            if (hdr_word_cnt == 10'd1023) begin
                hdr_bad_per1024 <= hdr_bad_acc + {10'd0, ~hdr_ok};
                hdr_bad_acc     <= 11'd0;
            end else begin
                hdr_bad_acc <= hdr_bad_acc + {10'd0, ~hdr_ok};
            end
        end
    end

    // 64b66b payload descrambler (after block lock)
    wire [63:0] dsc_data;
    wire        dsc_valid;
    wire [1:0]  dsc_hdr;
    descrambler_64 #(.SCR_ORDER(DSC_SCR_ORDER)) descrambler_i (
        .clk        (rxusrclk2),
        .rst        (rx_rst),
        .lock       (block_lock),
        .in_valid   (word66_valid),
        .in_payload (word66[65:2]),
        .in_hdr     (word66[1:0]),
        .out_valid  (dsc_valid),
        .out_data   (dsc_data),
        .out_hdr    (dsc_hdr)
    );
    
    wire [1:0] header_64b66b;
    assign header_64b66b = {dsc_hdr[0], dsc_hdr[1]};    //valid:01, unvalid:10
    localparam HEADER_VALID = 2'b01;    //valid
    localparam HEADER_UNVALID = 2'b10;  //unvalid

    // byte7 = data[63:56] = first received byte (MSB first on the line)
    wire [7:0] dsc_byte0 = dsc_data[ 7: 0];
    wire [7:0] dsc_byte1 = dsc_data[15: 8];
    wire [7:0] dsc_byte2 = dsc_data[23:16];
    wire [7:0] dsc_byte3 = dsc_data[31:24];
    wire [7:0] dsc_byte4 = dsc_data[39:32];
    wire [7:0] dsc_byte5 = dsc_data[47:40];
    wire [7:0] dsc_byte6 = dsc_data[55:48];
    wire [7:0] dsc_byte7 = dsc_data[63:56];

    ila_rx ila_rx_i (
        .clk     (rxusrclk2),
        .probe0  (word66),
        .probe1  (word66_valid),
        .probe2  (rxdata),
        .probe3  (hdr_ok),
        .probe4  (dsc_byte0),
        .probe5  (dsc_byte1),
        .probe6  (dsc_byte2),
        .probe7  (dsc_byte3),
        .probe8  (dsc_byte4),
        .probe9  (dsc_byte5),
        .probe10 (dsc_byte6),
        .probe11 (dsc_byte7),
        .probe12 (dsc_valid),
        .probe13 (dsc_hdr)
    );

    // ------------------------------------------------------------------
    // Recovered clock frequency counter (1 s gate from osc)
    // ------------------------------------------------------------------
    reg [26:0] gate_cnt = 27'd0;
    reg        gate     = 1'b0;
    always @(posedge osc_bufg) begin
        if (gate_cnt == 27'd99_999_999) begin
            gate_cnt <= 27'd0;
            gate     <= ~gate;
        end else begin
            gate_cnt <= gate_cnt + 27'd1;
        end
    end

    (* ASYNC_REG = "TRUE" *) reg [2:0] gate_sync = 3'b000;
    reg [31:0] rx_freq_acc = 32'd0;
    reg [31:0] rx_freq_hz  = 32'd0;   // rxusrclk cycles per second (expect 33,000,000)
    always @(posedge rxusrclk2) begin
        gate_sync <= {gate_sync[1:0], gate};
        if (gate_sync[1] & ~gate_sync[2])
            rx_freq_acc <= 32'd0;
        else if (gate_sync[1])
            rx_freq_acc <= rx_freq_acc + 32'd1;
        if (~gate_sync[1] & gate_sync[2])
            rx_freq_hz <= rx_freq_acc;
    end

    // ------------------------------------------------------------------
    //  clock 33MHz (GT)  --> 132MHz (SYSCLK)
    // ------------------------------------------------------------------
    wire clk_wiz_SYSCLK_locked;

  clk_wiz_SYSCLK clk_wiz_SYSCLK
   (
    // Clock out ports
    .SYSCLK(SYSCLK),     // output SYSCLK
    // Status and control signals
    .reset(~rx_fsm_reset_done), // input reset
    .locked(clk_wiz_SYSCLK_locked),       // output locked
   // Clock in ports
    .clk_in1(rxusrclk)      // input clk_in1
    );

    assign SYSCLK_rst = ~clk_wiz_SYSCLK_locked;

    // ------------------------------------------------------------------
    //  data FIFO 33MHz --> 132MHz
    // ------------------------------------------------------------------
    
    wire FIFO_rxclk_to_SYSCLK_wr_en;
    wire [1:0] header_sel;  //0: valid, 1:unvalid, 2:both valid and unvalid
    localparam HEADER_SEL_VALID = 0;
    localparam HEADER_SEL_UNVALID = 1;
    localparam HEADER_SEL_BOTH = 2;
    
    
    assign FIFO_rxclk_to_SYSCLK_wr_en = dsc_valid && (
                                        (header_sel == HEADER_SEL_VALID && header_64b66b == HEADER_VALID) ? 1'b1 :
                                        (header_sel == HEADER_SEL_UNVALID && header_64b66b == HEADER_UNVALID) ? 1'b1 :
                                        (header_sel == HEADER_SEL_BOTH &&
                                              (header_64b66b == HEADER_VALID || header_64b66b == HEADER_UNVALID)) ? 1'b1 :
                                        1'b0);
    wire FIFO_rxclk_to_SYSCLK_rd_en;
    wire FIFO_rxclk_to_SYSCLK_empty;
    assign FIFO_rxclk_to_SYSCLK_rd_en = ~FIFO_rxclk_to_SYSCLK_empty;
    
    wire [63:0] total_signal;
    wire dataupdate;
    
    FIFO_rxclk_to_SYSCLK FIFO_rxclk_to_SYSCLK (
        .rst(SYSCLK_rst),        // input wire rst
        .wr_clk(rxusrclk),  // input wire wr_clk
        .rd_clk(SYSCLK),  // input wire rd_clk
        .din(dsc_data[63:0]),        // input wire [63 : 0] din
        .wr_en(FIFO_rxclk_to_SYSCLK_wr_en),    // input wire wr_en
        .rd_en(FIFO_rxclk_to_SYSCLK_rd_en),    // input wire rd_en
        .dout(total_signal),      // output wire [63 : 0] dout
        .full(),      // output wire full
        .empty(FIFO_rxclk_to_SYSCLK_empty),    // output wire empty
        .valid(dataupdate)    // output wire valid
    );    
    
    // ------------------------------------------------------------------
    // counter
    // ------------------------------------------------------------------
    
    wire [6:0]      Timestamp;
    
    Counter Counter(
        .SYSCLK(SYSCLK),
        .RST(SYSCLK_rst),
        .dataupdate(dataupdate),
        .Timestamp(Timestamp[6:0])
    );        

//*******************************************************************************
//                               EventDataGenerator
//*******************************************************************************      
    
    wire DataOn;
    assign DataOn = 1;

    // Trigger (Pmod JB1, asynchronous) -> SYSCLK domain
    (* ASYNC_REG = "TRUE" *) reg [1:0] trigger_sync = 2'b00;
    always @(posedge SYSCLK) trigger_sync <= {trigger_sync[0], Trigger};
    wire trigger_sys = trigger_sync[1];

    EventDataGenerator EventDataGenerator(
        .SYSCLK(SYSCLK),
        .RST(SYSCLK_rst),
        .dataupdate(dataupdate),
        .total_signal(total_signal[63:0]),
        .trigger_check(trigger_sys),
        .Timestamp(Timestamp[6:0]),
        .tcp_tx_wr(tcp_tx_wr),
        .tcp_tx_data(tcp_tx_data[7:0]),
        .tcp_open_ack(tcp_open_ack),
        .tcp_tx_full(tcp_tx_full),
        .SiTCP_TCP_CLOSE_REQ(tcp_close_req),
        .DataOn(DataOn)
    );     



    // ------------------------------------------------------------------
    // 10 MHz clock from recovered clock: 33 MHz x30 = 990 MHz VCO, /99
    // ------------------------------------------------------------------
    wire clk10_mmcm, mmcm_fb, mmcm_locked, clk10;
    MMCME2_BASE #(
        .CLKIN1_PERIOD    (30.303),
        .DIVCLK_DIVIDE    (1),
        .CLKFBOUT_MULT_F  (30.0),
        .CLKOUT0_DIVIDE_F (99.0)
    ) mmcm_clk10_i (
        .CLKIN1   (rxusrclk2),
        .CLKFBIN  (mmcm_fb),
        .CLKFBOUT (mmcm_fb),
        .CLKFBOUTB(),
        .CLKOUT0  (clk10_mmcm),
        .CLKOUT0B (), .CLKOUT1 (), .CLKOUT1B(), .CLKOUT2 (), .CLKOUT2B(),
        .CLKOUT3  (), .CLKOUT3B(), .CLKOUT4 (), .CLKOUT5 (), .CLKOUT6 (),
        .LOCKED   (mmcm_locked),
        .PWRDWN   (1'b0),
        .RST      (~rx_fsm_reset_done)
    );
    BUFG clk10_bufg_i (.I(clk10_mmcm), .O(clk10));

    ODDR #(.DDR_CLK_EDGE("SAME_EDGE")) clk10_oddr_i (
        .Q (clk10_out),
        .C (clk10),
        .CE(1'b1),
        .D1(1'b1),
        .D2(1'b0),
        .R (~mmcm_locked),
        .S (1'b0)
    );

    // ------------------------------------------------------------------
    // VIO (osc domain). Status inputs are quasi-static.
    // ------------------------------------------------------------------
    vio_ctrl vio_ctrl_i (
        .clk        (osc_bufg),
        .probe_in0  ({1'b0, block_lock, pll0refclklost, mmcm_locked, rxresetdone,
                      rx_fsm_reset_done, tx_fsm_reset_done, pll0lock}),
        .probe_in1  (rx_freq_hz),
        .probe_in2  (hdr_bad_per1024),
        .probe_out0 (vio_soft_reset),
        .probe_out1 (vio_rxpolarity),
        .probe_out2 (vio_slip),
        .probe_out3(header_sel)
    );

    // ------------------------------------------------------------------
    // LEDs
    // ------------------------------------------------------------------
    reg [24:0] rx_hb  = 25'd0;
    reg [26:0] sys_hb = 27'd0;
    always @(posedge rxusrclk2)   rx_hb  <= rx_hb + 25'd1;
    always @(posedge osc_bufg) sys_hb <= sys_hb + 27'd1;

    assign led[0] = pll0lock;
    assign led[1] = rx_fsm_reset_done;
    assign led[2] = rxresetdone;
    assign led[3] = mmcm_locked;
    assign led[4] = (hdr_bad_per1024 == 11'd0);
    assign led[5] = block_lock;
    assign led[6] = rx_hb[24];
    assign led[7] = sys_hb[26];

endmodule
