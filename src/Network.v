`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/12/2019 05:59:07 PM
// Design Name: 
// Module Name: Network
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module Network(
        input           SYSCLK,
        input           RST,
        output          ETH_MDC,
        inout           ETH_MDIO,
        output          ETH_RST,
        input [3:0]     ETH_RXD,
        input           ETH_RXDV,
        output          ETH_GTXCLK,
        output          ETH_TXEN,
        output [3:0]    ETH_TXD,
        input           ETH_RXCLK,
        output          tcp_tx_full, 
        input [7:0]     tcp_tx_data,  
        input           tcp_tx_wr,
        output          tcp_close_req,
        output          tcp_open_ack, 
        output [31:0]   rbcp_addr,    
        output [7:0]    rbcp_wd,      
        output          rbcp_we,      
        input [7:0]     rbcp_rd,      
        output          rbcp_re,      
        input           rbcp_ack,
        output          rbcp_act,
        output [15:0]   SiTCP_IP_ADDR_OUT
);
   
    wire [31:0]     SiTCP_IP_ADDR;
    wire [15:0]     SiTCP_TCP_PORT;
    wire [15:0]     SiTCP_RBCP_PORT;
    
    assign SiTCP_IP_ADDR[31:0] = 32'hc0_a8_0a_11;
    
    assign SiTCP_TCP_PORT[15:0] = 16'd24;
    assign SiTCP_RBCP_PORT[15:0] = 16'd4660;

    wire ETH_RXCLK_IBUF;
    wire ETH_RXCLK_BUFR;
    //IBUF BUFG_ETH_RXCLK(.I(ETH_RXCLK), .O(ETH_RXCLK_IBUF));    
    //BUFG BUFG_ETH_TXCLK(.I(ETH_RXCLK_IBUF), .O(ETH_RXCLK_BUFG));

 
//------------------------------------------------------------------------------
//  RMII I/F
//------------------------------------------------------------------------------


    reg     [11:0]   p1_rmiiRxD      ;
    reg     [2:0]   p1_rmiiRxDv     ;




    wire [9:0] Ethenet_RX_SelectIO_out;

        Ethernet_RX_SelectIO Ethernet_RX_SelectIO
     (
        .data_in_from_pins({ETH_RXD[3:0], ETH_RXDV}), // input [4:0] data_in_from_pins
        .data_in_to_device(Ethenet_RX_SelectIO_out[9:0]), // output [9:0] data_in_to_device
        .clk_in(ETH_RXCLK), // input clk_in                            
        .clk_out(ETH_RXCLK_BUFR), // output clk_out
        .io_reset(RST) // input io_reset
    ); 

    always@(posedge ETH_RXCLK_BUFR)begin
        p1_rmiiRxD[11:0] <= {Ethenet_RX_SelectIO_out[9:6], Ethenet_RX_SelectIO_out[4:1], p1_rmiiRxD[11:8]};
        p1_rmiiRxDv[2:0] <= {Ethenet_RX_SelectIO_out[5], Ethenet_RX_SelectIO_out[0], p1_rmiiRxDv[2]};
    end


        reg     [11:0]   p2_rmiiRxD      ;
        reg     [2:0]   p2_rmiiRxDv     ;

        always @(posedge ETH_RXCLK_BUFR) begin
            p2_rmiiRxD[11:0]     <= p1_rmiiRxD[11:0];
            p2_rmiiRxDv[2:0]    <= p1_rmiiRxDv[2:0];
        end


        reg     [1:0]   rmiiRxSel   ;
        reg     [11:0]   rmiiRxD     ;
        reg     [2:0]   rmiiRxDv    ;

        always @(posedge ETH_RXCLK_BUFR) begin
            rmiiRxSel[1]    <= p2_rmiiRxDv[2] & (~rmiiRxSel[0] & (p2_rmiiRxD[11:8] == 4'b1101) & ~(p2_rmiiRxD[7:4] == 4'b1101) | rmiiRxSel[1]);
            rmiiRxSel[0]    <= p2_rmiiRxDv[1] & (~rmiiRxSel[1] & (p2_rmiiRxD[7:4] == 4'b1101)                       | rmiiRxSel[0]);
            rmiiRxD[11:0]   <= p2_rmiiRxD[11:0];
            rmiiRxDv[2:0]   <= p2_rmiiRxDv[2:0];
        end

        reg     [7:0]   miiRxD  ;
        reg             miiRxDv ;

        always @(posedge ETH_RXCLK_BUFR) begin
            miiRxD[7:0] <= (rmiiRxSel[1] ? rmiiRxD[11:4] : rmiiRxD[7:0]);
            miiRxDv     <=  rmiiRxSel[1] & (&rmiiRxDv[2:1]) | rmiiRxSel[0] & (&rmiiRxDv[1:0]);
        end


    wire TX_CLK_125M;
    wire TX_CLK_250M;
  Ethernet_TX_CLK Ethernet_TX_CLK
   (
    // Clock out ports
    .clk_out1(TX_CLK_125M),     // output clk_out1
    .clk_out2(TX_CLK_250M),     // output clk_out2
    // Status and control signals
    .reset(RST), // input reset
    .locked(),       // output locked
   // Clock in ports
    .clk_in1(ETH_RXCLK_BUFR));      // input clk_in1


        wire GMII_COL;
        wire GMII_CRS;
        wire [7:0] GMII_RXD;
        wire [7:0] GMII_TXD;
        wire GMII_TX_EN;
        wire GMII_RX_DV;
        wire GMII_RX_ER;
        
        assign  GMII_RX_DV      = miiRxDv   ;
        assign  GMII_RXD[7:0]   = miiRxD[7:0];
        assign  GMII_RX_ER      = 1'b0;
        assign  GMII_CRS        = 1'b0;
        assign  GMII_COL        = 1'b0;

        reg     [7:0]   gmiiTxD     ;
        reg             gmiiTxEn    ;


        always @(posedge TX_CLK_250M) begin
            gmiiTxD[7:0]    <= GMII_TXD[7:0];
            gmiiTxEn        <= GMII_TX_EN;
        end

        reg     [3:0]   ethTxd      ;
        reg             ethTxSel    ;
        reg             ethTxEn     ;

        always @(posedge TX_CLK_250M) begin
            ethTxd[3:0] <= (ethTxSel ? gmiiTxD[7:4] : gmiiTxD[3:0]);
            ethTxSel    <= gmiiTxEn & ~ethTxSel;
            ethTxEn     <= gmiiTxEn ;
        end

    (* IOB = "FORCE" *)   reg     [3:0]   orEthTxd    ;
    (* IOB = "FORCE" *)   reg             orEthEn     ;

        always @(negedge TX_CLK_250M) begin
            orEthTxd[3:0]   <= ethTxd[3:0]  ;
            orEthEn         <= ethTxEn      ;
        end

        assign  ETH_TXD[3:0]    = orEthTxd[3:0];
        assign  ETH_TXEN          = orEthEn;
 
 
 
//------------------------------------------------------------------------------
//  SiTCP Core
//------------------------------------------------------------------------------
   //wire  TIM_1US;
   //assign GMII_TX_CLK = ~GMII_RX_CLK;
   //wire    [7:0]   GMII_TXD_ALL    ;
   //reg     [3:0]    GMII_TXD_ALL_level1;
   //reg              ETH_TXEN_level2;
  
  
   //wire ETH_TXEN_level1;
   //always@(negedge ETH_RXCLK_BUFG)begin
   //     GMII_TXD_ALL_level1[3:0] <= GMII_TXD_ALL[3:0];
   //     ETH_TXEN_level2 <= ETH_TXEN_level1;
   //end
   //assign ETH_TXD[3:0] = GMII_TXD_ALL_level1[3:0];
   //assign ETH_TXEN = ETH_TXEN_level2;
   //
   //wire    [7:0]   GMII_RXD_ALL    ;
   //assign GMII_RXD_ALL[7:0] = {4'b0000,ETH_RXD[3:0]};





    wire ETH_MDIO_OE;
    wire ETH_MDIO_OUT;
    assign ETH_MDIO = ETH_MDIO_OE ? ETH_MDIO_OUT : 1'bz;
 
    wire [15:0]     TCP_RX_WC;
    wire            TCP_RX_WR;
    wire [7:0]      TCP_RX_DATA;
 
    WRAP_SiTCP_GMII_XC7A_32K
   #(132) // = System clock frequency(MHz), integer only
    SiTCP(
       .CLK            (SYSCLK          ),  // in  : System Clock >129MHz
       .RST            (RST              ),  // in  : System reset (Asynchronous)
       .MAC_SELECT     (6'd1                ),
       // Configuration parameters
       //.FORCE_DEFAULTn (1'b0          ),  // in  : Load default parameters       
       .EXT_IP_ADDR    (SiTCP_IP_ADDR[31:0]  ),
       .EXT_TCP_PORT   (SiTCP_TCP_PORT[15:0] ),  // in  : TCP port[15:0]
       .EXT_RBCP_PORT  (SiTCP_RBCP_PORT[15:0]),  // in  : RBCP port[15:0]
       .PHY_ADDR       (5'b00001             ),  // in  : PHY-device MIF address[4:0]
       .MY_MAC_ADDR (),
       // EEPROM
       //.EEPROM_CS      (          ),  // out : Chip select
       //.EEPROM_SK      (          ),  // out : Serial data clock
       //.EEPROM_DI      (          ),  // out : Serial write data
       //.EEPROM_DO      (1'b0         ),  // in  : Serial read data
       //.USR_REG_X3C    (                     ),  // out : Stored at 0xFFFF_FF3C
       //.USR_REG_X3D    (                     ),  // out : Stored at 0xFFFF_FF3D
       //.USR_REG_X3E    (                     ),  // out : Stored at 0xFFFF_FF3E
       //.USR_REG_X3F    (                     ),  // out : Stored at 0xFFFF_FF3F
       // MII interface
       .GMII_RSTn      (ETH_RST              ),  // out : PHY reset
       .GMII_1000M     (1'b1           ),  // in  : GMII mode (0:MII, 1:GMII)
       // TX
       .GMII_TX_CLK    (TX_CLK_125M      ),  // in  : Tx clock
       .GMII_TX_EN     (GMII_TX_EN            ),  // out : Tx enable
       .GMII_TXD       (GMII_TXD[7:0]        ),  // out : Tx data[7:0]
       .GMII_TX_ER     (            ),  // out : TX error                 
       // RX
       .GMII_RX_CLK    (ETH_RXCLK_BUFR      ),  // in  : Rx clock
       .GMII_RX_DV     (GMII_RX_DV          ),  // in  : Rx data valid
       .GMII_RXD       (GMII_RXD[7:0]       ),  // in  : Rx data[7:0]
       .GMII_RX_ER     (GMII_RX_ER          ),  // in  : Rx error  
       .GMII_CRS       (GMII_CRS            ),  // in  : Carrier sense
       .GMII_COL       (GMII_COL            ),  // in  : Collision detected
       // Management IF
       .GMII_MDC       (ETH_MDC             ),  // out : Clock for MDIO
       .GMII_MDIO_IN   (ETH_MDIO            ),  // in  : Data
       .GMII_MDIO_OUT  (ETH_MDIO_OUT        ),  // out : Data
       .GMII_MDIO_OE   (ETH_MDIO_OE         ),  // out : MDIO output enable
       // User I/F
       .SiTCP_RST      (             ),  // out : Reset for SiTCP and related circuits
       // TCP connection control
       .TCP_OPEN_REQ   (1'b0                 ),  // in  : Reserved input, shoud be 0
       .TCP_OPEN_ACK   (tcp_open_ack         ),  // out : Acknowledge for open (=Socket busy)
       .TCP_ERROR      (                     ),  // out : TCP error, its active period is equal to MSL
       .TCP_CLOSE_REQ  (tcp_close_req        ),  // out : Connection close request
       .TCP_CLOSE_ACK  (tcp_close_req        ),  // in  : Acknowledge for closing
       // FIFO I/F
       .TCP_RX_WC      (1'b1      ),  // in  : Rx FIFO write count[15:0] (Unused bits should be set 1)
       .TCP_RX_WR      (            ),  // out : Write enable
       .TCP_RX_DATA    (     ),  // out : Write data[7:0]
       .TCP_TX_FULL    (tcp_tx_full          ),  // out : Almost full flag
       .TCP_TX_WR      (tcp_tx_wr            ),  // in  : Write enable
       .TCP_TX_DATA    (tcp_tx_data[7:0]     ),  // in  : Write data[7:0]
       // RBCP
       .RBCP_ACT       (rbcp_act             ),  // out : RBCP active
       .RBCP_ADDR      (rbcp_addr[31:0]      ),  // out : Address[31:0]
       .RBCP_WD        (rbcp_wd[7:0]         ),  // out : Data[7:0]
       .RBCP_WE        (rbcp_we              ),  // out : Write enable
       .RBCP_RE        (rbcp_re              ),  // out : Read enable
       .RBCP_ACK       (rbcp_ack             ),  // in  : Access acknowledge
       .RBCP_RD        (rbcp_rd[7:0]         ),   // in  : Read data[7:0]
       .next_board_IP_addr(1'b0),
       .next_board_MAC_addr(1'b0)
    );    
    


   
    ODDR ODDR_clk_out(
        .Q(ETH_GTXCLK),
        .D1(1'b0),
        .D2(1'b1),
        .CE(1'b1),
        .C(TX_CLK_125M),
        .R(1'b0),
        .S(1'b0)
    );





    
    
endmodule
