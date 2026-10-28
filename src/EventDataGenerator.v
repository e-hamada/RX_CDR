`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/25/2020 01:57:09 PM
// Design Name: 
// Module Name: EventDataGenerator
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


module EventDataGenerator(
        input       SYSCLK,
        input       RST,
        input       dataupdate,
        input [63:0] total_signal,
        input       trigger_check,
        input [6:0] Timestamp,
        output          tcp_tx_wr,         
        output [7:0]    tcp_tx_data,        
        input           tcp_open_ack,
        input           tcp_tx_full,
        input           SiTCP_TCP_CLOSE_REQ,
        input           DataOn
                     
    );
    
    
    wire DataOn2;
    assign DataOn2 = tcp_open_ack & DataOn & ~SiTCP_TCP_CLOSE_REQ;    
    
    wire DATA_FIFO_SiTCP_almost_full;
//------------------------------------------------    
//get data and save it to FIFO
//
//  72bit --> 8bit x 8ch + 1bit(flag) + 7bit(Timestamp)
//------------------------------------------------
    wire [71:0] FIFO_Data;
    wire        almost_full;
    wire        FIFO_wr_en;
    wire        FIFO_rd_en;
    wire [71:0] FIFO_Data_out;
    wire        FIFO_empty;

    reg [71:0]  reg_FIFO_Data;
    reg         reg_FIFO_wr_en;
    
    reg         data_move;
    always@(posedge SYSCLK or posedge RST)begin
        if(RST)begin
            reg_FIFO_Data[71:0] <= 72'h0;
            reg_FIFO_wr_en <= 1'b0;
            data_move <= 1'b0;
        end
        else if(dataupdate)begin
            if(~almost_full)begin
                if(~data_move)begin
                    reg_FIFO_Data[71:0] <= {1'b0, trigger_check, Timestamp[5:0], total_signal[63:0]};
                    reg_FIFO_wr_en <= 1'b1;
                end                
                else if(data_move)begin
                    reg_FIFO_Data[71:0] <= {1'b1, trigger_check, Timestamp[5:0], total_signal[63:0]};
                    reg_FIFO_wr_en <= 1'b1;
                end

                data_move <= 1'b0;
            end
            else if(almost_full)begin
                reg_FIFO_Data[71:0] <= 72'h0;
                reg_FIFO_wr_en <= 1'b0;
                data_move <= 1'b1;
            end
        end
        else begin
            reg_FIFO_Data[71:0] <= 72'h0;
            reg_FIFO_wr_en <= 1'b0;            
        end
    end

    assign FIFO_Data[71:0] = reg_FIFO_Data[71:0];
    assign FIFO_wr_en = reg_FIFO_wr_en & DataOn2;

    Data_FIFO Data_FIFO (
        .clk(SYSCLK),                  // input wire clk
        .srst(RST),                // input wire srst
        .din(FIFO_Data[71:0]),                  // input wire [15 : 0] din
        .wr_en(FIFO_wr_en),              // input wire wr_en
        .rd_en(FIFO_rd_en),              // input wire rd_en
        .dout(FIFO_Data_out[71:0]),                // output wire [15 : 0] dout
        .full(),                // output wire full
        .almost_full(almost_full),  // output wire almost_full
        .empty(FIFO_empty)              // output wire empty
    );        
    
//----------------------------------------------
//get FIFO data and send it to SiTCP
//----------------------------------------------

    localparam [4:0] STATE_READY = 5'h0;
    localparam [4:0] STATE_START = 5'h1;
    localparam [4:0] STATE_SEND_TIME = 5'h2;
    localparam [4:0] STATE_FULL_TIME = 5'h3;
    localparam [4:0] STATE_SEND_DATA0 = 5'h4;
    localparam [4:0] STATE_FULL_DATA0 = 5'h5;
    localparam [4:0] STATE_SEND_DATA1 = 5'h6;
    localparam [4:0] STATE_FULL_DATA1 = 5'h7;
    localparam [4:0] STATE_SEND_DATA2 = 5'h8;
    localparam [4:0] STATE_FULL_DATA2 = 5'h9;
    localparam [4:0] STATE_SEND_DATA3 = 5'hA;
    localparam [4:0] STATE_FULL_DATA3 = 5'hB;
    localparam [4:0] STATE_SEND_DATA4 = 5'hC;
    localparam [4:0] STATE_FULL_DATA4 = 5'hD;
    localparam [4:0] STATE_SEND_DATA5 = 5'hE;
    localparam [4:0] STATE_FULL_DATA5 = 5'hF;
    localparam [4:0] STATE_SEND_DATA6 = 5'h10;
    localparam [4:0] STATE_FULL_DATA6 = 5'h11;
    localparam [4:0] STATE_SEND_DATA7 = 5'h12;
    localparam [4:0] STATE_FULL_DATA7 = 5'h13;                        


    reg     FF_datataking;
    wire    FF_datataking_start;
    wire    FF_finish;
    always@(posedge SYSCLK or posedge RST)begin
        if(RST)begin
            FF_datataking <= 1'b0;
        end
        else if(~FF_datataking && ~FIFO_empty)begin
            FF_datataking <= 1'b1;
        end
        else if(FF_finish)begin
            FF_datataking <= 1'b0;
        end
    end

    reg FF_datataking_old;
    always@(posedge SYSCLK)begin
        FF_datataking_old <= FF_datataking;
    end

    assign FF_datataking_start = (FF_datataking & ~FF_datataking_old);
    assign FIFO_rd_en = FF_datataking_start;

    reg [4:0] FF_state;
    always@(posedge SYSCLK or posedge RST)begin
        if(RST)begin
            FF_state[4:0] <= STATE_READY;
        end
        else if(FF_state[4:0] == STATE_READY)begin
            if(FF_datataking_start)begin
                FF_state[4:0] <= STATE_START;
            end
        end
        else if(FF_state[4:0] == STATE_START)begin
            if(~DATA_FIFO_SiTCP_almost_full)begin
                FF_state[4:0] <= STATE_SEND_TIME;
            end
        end
        else if(FF_state[4:0] == STATE_SEND_TIME)begin
            if(DATA_FIFO_SiTCP_almost_full)begin
                FF_state[4:0] <= STATE_FULL_TIME;
            end
            else begin
                FF_state[4:0] <= STATE_SEND_DATA0;
            end
        end    
        else if(FF_state[4:0] == STATE_FULL_TIME)begin
            if(~DATA_FIFO_SiTCP_almost_full)begin
                FF_state[4:0] <= STATE_SEND_DATA0;
            end
        end
        else if(FF_state[4:0] == STATE_SEND_DATA0)begin
            if(DATA_FIFO_SiTCP_almost_full)begin
                FF_state[4:0] <= STATE_FULL_DATA0;
            end
            else begin
                FF_state[4:0] <= STATE_SEND_DATA1;
            end
        end   
        else if(FF_state[4:0] == STATE_FULL_DATA0)begin
            if(~DATA_FIFO_SiTCP_almost_full)begin
                FF_state[4:0] <= STATE_SEND_DATA1;
            end
        end   
        
        else if(FF_state[4:0] == STATE_SEND_DATA1)begin
            if(DATA_FIFO_SiTCP_almost_full)begin
                FF_state[4:0] <= STATE_FULL_DATA1;
            end
            else begin
                FF_state[4:0] <= STATE_SEND_DATA2;
            end
        end   
        else if(FF_state[4:0] == STATE_FULL_DATA1)begin
            if(~DATA_FIFO_SiTCP_almost_full)begin
                FF_state[4:0] <= STATE_SEND_DATA2;
            end
        end     
   
        else if(FF_state[4:0] == STATE_SEND_DATA2)begin
            if(DATA_FIFO_SiTCP_almost_full)begin
                FF_state[4:0] <= STATE_FULL_DATA2;
            end
            else begin
                FF_state[4:0] <= STATE_SEND_DATA3;
            end
        end   
        else if(FF_state[4:0] == STATE_FULL_DATA2)begin
            if(~DATA_FIFO_SiTCP_almost_full)begin
                FF_state[4:0] <= STATE_SEND_DATA3;
            end
        end     
     
        else if(FF_state[4:0] == STATE_SEND_DATA3)begin
            if(DATA_FIFO_SiTCP_almost_full)begin
                FF_state[4:0] <= STATE_FULL_DATA3;
            end
            else begin
                FF_state[4:0] <= STATE_SEND_DATA4;
            end
        end
        else if(FF_state[4:0] == STATE_FULL_DATA3)begin
            if(~DATA_FIFO_SiTCP_almost_full)begin
                FF_state[4:0] <= STATE_SEND_DATA4;
            end
        end  
   
        else if(FF_state[4:0] == STATE_SEND_DATA4)begin
            if(DATA_FIFO_SiTCP_almost_full)begin
                FF_state[4:0] <= STATE_FULL_DATA4;
            end
            else begin
                FF_state[4:0] <= STATE_SEND_DATA5;
            end
        end
        else if(FF_state[4:0] == STATE_FULL_DATA4)begin
            if(~DATA_FIFO_SiTCP_almost_full)begin
                FF_state[4:0] <= STATE_SEND_DATA5;
            end
        end  

        else if(FF_state[4:0] == STATE_SEND_DATA5)begin
            if(DATA_FIFO_SiTCP_almost_full)begin
                FF_state[4:0] <= STATE_FULL_DATA5;
            end
            else begin
                FF_state[4:0] <= STATE_SEND_DATA6;
            end
        end
        else if(FF_state[4:0] == STATE_FULL_DATA5)begin
            if(~DATA_FIFO_SiTCP_almost_full)begin
                FF_state[4:0] <= STATE_SEND_DATA6;
            end
        end  

        else if(FF_state[4:0] == STATE_SEND_DATA6)begin
            if(DATA_FIFO_SiTCP_almost_full)begin
                FF_state[4:0] <= STATE_FULL_DATA6;
            end
            else begin
                FF_state[4:0] <= STATE_SEND_DATA7;
            end
        end
        else if(FF_state[4:0] == STATE_FULL_DATA6)begin
            if(~DATA_FIFO_SiTCP_almost_full)begin
                FF_state[4:0] <= STATE_SEND_DATA7;
            end
        end  

        else if(FF_state[4:0] == STATE_SEND_DATA7)begin
            FF_state[4:0] <= STATE_READY;
        end
    end


    assign FF_finish = (FF_state[4:0] == STATE_SEND_DATA7);


    reg [4:0] FF_state_old;
    reg [71:0] FIFO_Data_out_old;
    always@(posedge SYSCLK)begin
        FF_state_old[4:0] <= FF_state[4:0];
        FIFO_Data_out_old[71:0] <= FIFO_Data_out[71:0];
    end


    wire tcp_tx_wr_level1;
    wire [7:0] tcp_tx_data_level1;

    assign tcp_tx_wr_level1 =  (FF_state_old[4:0] == STATE_READY) ? 1'b0 :
                        (FF_state_old[4:0] == STATE_START) ? 1'b0 :
                        (FF_state_old[4:0] == STATE_SEND_TIME) ? 1'b1 :
                        (FF_state_old[4:0] == STATE_FULL_TIME) ? 1'b0 : 
                        (FF_state_old[4:0] == STATE_SEND_DATA0) ? 1'b1 : 
                        (FF_state_old[4:0] == STATE_FULL_DATA0) ? 1'b0 :
                        (FF_state_old[4:0] == STATE_SEND_DATA1) ? 1'b1 :
                        (FF_state_old[4:0] == STATE_FULL_DATA1) ? 1'b0 :
                        (FF_state_old[4:0] == STATE_SEND_DATA2) ? 1'b1 :                  
                        (FF_state_old[4:0] == STATE_FULL_DATA2) ? 1'b0 :
                        (FF_state_old[4:0] == STATE_SEND_DATA3) ? 1'b1 :
                        (FF_state_old[4:0] == STATE_FULL_DATA3) ? 1'b0 :
                        (FF_state_old[4:0] == STATE_SEND_DATA4) ? 1'b1 :
                        (FF_state_old[4:0] == STATE_FULL_DATA4) ? 1'b0 :
                        (FF_state_old[4:0] == STATE_SEND_DATA5) ? 1'b1 :
                        (FF_state_old[4:0] == STATE_FULL_DATA5) ? 1'b0 :
                        (FF_state_old[4:0] == STATE_SEND_DATA6) ? 1'b1 :
                        (FF_state_old[4:0] == STATE_FULL_DATA6) ? 1'b0 :
                        (FF_state_old[4:0] == STATE_SEND_DATA7) ? 1'b1 :
                        1'b0;

    assign tcp_tx_data_level1[7:0] =   (FF_state_old[4:0] == STATE_READY) ? 8'h0 :
                                (FF_state_old[4:0] == STATE_START) ? 8'h0 :
                                (FF_state_old[4:0] == STATE_SEND_TIME) ? FIFO_Data_out_old[71:64] :
                                (FF_state_old[4:0] == STATE_FULL_TIME) ? 8'h0 :
                                (FF_state_old[4:0] == STATE_SEND_DATA0) ? FIFO_Data_out_old[63:56] : 
                                (FF_state_old[4:0] == STATE_FULL_DATA0) ? 8'h0 :
                                (FF_state_old[4:0] == STATE_SEND_DATA1) ? FIFO_Data_out_old[55:48] : 
                                (FF_state_old[4:0] == STATE_FULL_DATA1) ? 8'h0 :
                                (FF_state_old[4:0] == STATE_SEND_DATA2) ? FIFO_Data_out_old[47:40] : 
                                (FF_state_old[4:0] == STATE_FULL_DATA2) ? 8'h0 :
                                (FF_state_old[4:0] == STATE_SEND_DATA3) ? FIFO_Data_out_old[39:32] : 
                                (FF_state_old[4:0] == STATE_FULL_DATA3) ? 8'h0 :
                                (FF_state_old[4:0] == STATE_SEND_DATA4) ? FIFO_Data_out_old[31:24] : 
                                (FF_state_old[4:0] == STATE_FULL_DATA4) ? 8'h0 :
                                (FF_state_old[4:0] == STATE_SEND_DATA5) ? FIFO_Data_out_old[23:16] : 
                                (FF_state_old[4:0] == STATE_FULL_DATA5) ? 8'h0 :
                                (FF_state_old[4:0] == STATE_SEND_DATA6) ? FIFO_Data_out_old[15:8] : 
                                (FF_state_old[4:0] == STATE_FULL_DATA6) ? 8'h0 :
                                (FF_state_old[4:0] == STATE_SEND_DATA7) ? FIFO_Data_out_old[7:0] : 
                                8'h0;
  
    reg tcp_tx_wr_level1_old;
    reg [7:0] tcp_tx_data_level1_old;
    always@(posedge SYSCLK)begin
        tcp_tx_wr_level1_old <= tcp_tx_wr_level1;
        tcp_tx_data_level1_old[7:0] <= tcp_tx_data_level1[7:0];
    end
    
    
//--------------------------------------------------
//FIFO for SiTCP
//--------------------------------------------------    
    
    wire DATA_FIFO_SiTCP_empty;
    wire DATA_FIFO_SiTCP_rd_en;
    
    assign DATA_FIFO_SiTCP_rd_en = ~DATA_FIFO_SiTCP_empty & ~tcp_tx_full;
    
    wire [7:0] DATA_FIFO_SiTCP_dout;
    wire [15:0] DATA_FIFO_SiTCP_data_count; 
    
    DATA_FIFO_SiTCP DATA_FIFO_SiTCP (
        .clk(SYSCLK),                // input wire clk
        .srst(RST),              // input wire srst
        .din(tcp_tx_data_level1_old[7:0]),                // input wire [7 : 0] din
        .wr_en(tcp_tx_wr_level1_old),            // input wire wr_en
        .rd_en(DATA_FIFO_SiTCP_rd_en),            // input wire rd_en
        .dout(DATA_FIFO_SiTCP_dout),              // output wire [7 : 0] dout
        .full(),              // output wire full
        .empty(DATA_FIFO_SiTCP_empty),            // output wire empty
        .data_count(DATA_FIFO_SiTCP_data_count[15:0])  // output wire [12 : 0] data_count
    );
        
    assign DATA_FIFO_SiTCP_almost_full = (DATA_FIFO_SiTCP_data_count[15:4] == 12'hFFF); //  almost full

    reg [1:0] DATA_FIFO_SiTCP_rd_en_old;
    reg [7:0] DATA_FIFO_SiTCP_dout_old;
    always@(posedge SYSCLK)begin
        DATA_FIFO_SiTCP_rd_en_old[0] <= DATA_FIFO_SiTCP_rd_en;
        DATA_FIFO_SiTCP_rd_en_old[1] <= DATA_FIFO_SiTCP_rd_en_old[0];
        DATA_FIFO_SiTCP_dout_old <= DATA_FIFO_SiTCP_dout;
    end

    assign tcp_tx_data[7:0] = DATA_FIFO_SiTCP_dout_old;
    assign tcp_tx_wr = DATA_FIFO_SiTCP_rd_en_old[1];



endmodule
