// Simulation stub for src/Network.v (SiTCP .ngc cannot be simulated in xsim)
//  TCP: always connected (open_ack = 1), never full, no close request
//  RBCP: idle. Ethernet pins: idle.
`timescale 1ns / 1ps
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
    assign tcp_tx_full   = 1'b0;
    assign tcp_close_req = 1'b0;
    assign tcp_open_ack  = 1'b1;
    assign rbcp_addr = 32'd0;  assign rbcp_wd = 8'd0;
    assign rbcp_we   = 1'b0;   assign rbcp_re = 1'b0;  assign rbcp_act = 1'b0;
    assign ETH_MDC = 1'b0;  assign ETH_MDIO = 1'bz;  assign ETH_RST = 1'b0;
    assign ETH_GTXCLK = 1'b0;  assign ETH_TXEN = 1'b0;  assign ETH_TXD = 4'd0;
    assign SiTCP_IP_ADDR_OUT = 16'd0;
endmodule
