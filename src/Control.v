`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2017/01/19 16:54:01
// Design Name: 
// Module Name: Control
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


module Control(
        SYSCLK,           // in  : System Clock >129MHz
        RST,          // in  : System reset (Asynchronous)
        RBCP_ACT,      // in : RBCP active
        RBCP_ADDR,     // in : Address[31:0]
        RBCP_WD,       // in : Data[7:0]
        RBCP_WE,       // in : Write enable
        RBCP_RE,       // in : Read enable
        RBCP_ACK,      // out  : Access acknowledge
        RBCP_RD,       // out  : Read data[7:0]
        DataOn,   
        TX_cont_start,
        num_ASD,
        SSB_TX,
        SSB_AC,
        TX_data,
        SPI_write_data,
        in_delay_reset,
        //clk_reset,
        //io_reset,
        //tap_data,
        //tap_FOUT,
        //tap_data_out,
        //tap_FOUT_out,
        SyncHeader_sel,
        AFE_RST,
        TPIN,
        Trigger_Delay,
        Window_Size                                                
    );

    input           SYSCLK;
    input           RST;
    input           RBCP_ACT;
    input [31:0]    RBCP_ADDR;
    input [7:0]     RBCP_WD;
    input           RBCP_WE;
    output [7:0]    RBCP_RD;
    input           RBCP_RE;
    output          RBCP_ACK;
    output          DataOn;
    output          TX_cont_start;
    output [7:0]    num_ASD;
    output [2:0]    SSB_TX;
    output [2:0]    SSB_AC;
    output [2047:0]  TX_data;    
    output [6*8-1:0] SPI_write_data;
    output          in_delay_reset;
     
    output          SyncHeader_sel;  
    output AFE_RST;
    output TPIN;
    output [9:0] Trigger_Delay;
    output [9:0] Window_Size;
         
//*******************************************************************
//                    FPGA Internal Register
//*******************************************************************

    wire        RBCP_ACK_write;
    wire [7:0]  RBCP_RD_read;
    wire        RBCP_ACK_read;
    wire        ADC_RESET_level1;

    rbcp_write rbcp_write(
		.CLK(SYSCLK),
		.RST(RST),     ////////<-RST ga ii? 
		.RBCP_ACT(RBCP_ACT),
		.RBCP_WE(RBCP_WE),
		.RBCP_ADDR(RBCP_ADDR[31:0]),
		.RBCP_WD(RBCP_WD[7:0]),
		.RBCP_ACK_write(RBCP_ACK_write),
        .DataOn(DataOn),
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
	

    rbcp_read rbcp_read(
        .CLK(SYSCLK),
        .RBCP_ACT(RBCP_ACT),
        .RBCP_RE(RBCP_RE),
        .RBCP_ADDR(RBCP_ADDR[31:0]),
        .RBCP_RD(RBCP_RD_read[7:0]),
        .RBCP_ACK_read(RBCP_ACK_read),
        .DataOn(DataOn),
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


 
//*******************************************************************
//                             Set
//*******************************************************************

        assign RBCP_RD[7:0] = (RBCP_ACK_read == 1'b1) ? RBCP_RD_read : 8'h0;     
        assign RBCP_ACK = RBCP_ACK_read | RBCP_ACK_write;




endmodule
