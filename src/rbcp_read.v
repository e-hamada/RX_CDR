`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date:    20:27:32 01/19/2015 
// Design Name: 
// Module Name:    rbcp_read 
// Project Name: 
// Target Devices: 
// Tool versions: 
// Description: 
//
// Dependencies: 
//
// Revision: 
// Revision 0.01 - File Created
// Additional Comments: 
//
//////////////////////////////////////////////////////////////////////////////////
module rbcp_read(
		CLK,
		RBCP_ACT,
		RBCP_RE,
		RBCP_ADDR,
		RBCP_RD,
		RBCP_ACK_read,
        DataOn,
        TX_cont_start,
        num_ASD,
        SSB_TX,
        SSB_AC,
        TX_data,
        SPI_write_data,
        SyncHeader_sel,
        AFE_RST,
        TPIN,
        Trigger_Delay,
        Window_Size          
    );


	input					CLK;
	input           	    RBCP_ACT  ;
    input   [31:0]  	    RBCP_ADDR ;
    output   [7:0]   	    RBCP_RD   ;
    input           	    RBCP_RE   ;
    output     	     	    RBCP_ACK_read  ;	
    
    input                   DataOn;
    input         TX_cont_start;
    input [7:0]   num_ASD;
    input [2:0]   SSB_TX;
    input [2:0]   SSB_AC;
    input [2047:0] TX_data;     
    input [6*8-1:0] SPI_write_data;

    input         SyncHeader_sel;
    input         AFE_RST;
    input         TPIN;
    input [9:0] Trigger_Delay;
    input [9:0] Window_Size;


	reg [7:0] 	reg_read_value;
	reg 			read_on;
	reg  [31:0]	reg_RBCP_ADDR;
	reg reg_RBCP_ACK_read1;
	
	
	always@(posedge CLK)begin
		if(RBCP_ACT == 1'b1 && RBCP_RE == 1'b1)begin
			reg_RBCP_ADDR <= RBCP_ADDR;
			read_on <= 1'b1;
		end
		else begin
			reg_RBCP_ADDR <= 32'h0;
			read_on <= 1'b0;
		end
	end

	
	always@(posedge CLK)begin
		if(read_on == 1'b1)begin			
			//read register
			case (reg_RBCP_ADDR)
				32'h01 : //DataOn
					begin
						reg_read_value[7:0] <= {6'h0, DataOn};
						reg_RBCP_ACK_read1 <= 1'b1;
					end		
				32'h02 : 
					begin
						reg_read_value[7:0] <= {7'h0, TX_cont_start};
						reg_RBCP_ACK_read1 <= 1'b1;
					end		
				32'h03 : 
					begin
						reg_read_value[7:0] <= num_ASD[7:0];
						reg_RBCP_ACK_read1 <= 1'b1;
					end		
				32'h04 : 
					begin
						reg_read_value[7:0] <= {5'h0, SSB_TX[2:0]};
						reg_RBCP_ACK_read1 <= 1'b1;
					end		
				32'h05 : 
					begin
						reg_read_value[7:0] <= {5'h0, SSB_AC[2:0]};
						reg_RBCP_ACK_read1 <= 1'b1;
					end		
                    
                 
				32'h10 : 
                    begin
                        reg_read_value[7:0] <= {7'h0, SyncHeader_sel};
                        reg_RBCP_ACK_read1 <= 1'b1;
                    end     
				32'h11 : 
                    begin
                        reg_read_value[7:0] <= {7'h0, AFE_RST};
                        reg_RBCP_ACK_read1 <= 1'b1;
                    end    
				32'h12 : 
                    begin
                        reg_read_value[7:0] <= {7'h0, TPIN};
                        reg_RBCP_ACK_read1 <= 1'b1;
                    end                            
				32'h20: 
                    begin
                        reg_read_value[7:0] <= SPI_write_data[7:0];
                        reg_RBCP_ACK_read1 <= 1'b1;
                    end  
                32'h21 : 
                    begin
                        reg_read_value[7:0] <= SPI_write_data[15:8];
                        reg_RBCP_ACK_read1 <= 1'b1;
                    end                      
                32'h22 : 
                    begin
                        reg_read_value[7:0] <= SPI_write_data[23:16];
                        reg_RBCP_ACK_read1 <= 1'b1;
                    end    
				32'h23: 
                    begin
                        reg_read_value[7:0] <= SPI_write_data[31:24];
                        reg_RBCP_ACK_read1 <= 1'b1;
                    end  
                32'h24 : 
                    begin
                        reg_read_value[7:0] <= SPI_write_data[39:32];
                        reg_RBCP_ACK_read1 <= 1'b1;
                    end                      
                32'h25 : 
                    begin
                        reg_read_value[7:0] <= SPI_write_data[47:40];
                        reg_RBCP_ACK_read1 <= 1'b1;
                    end
                32'h26 : 
                    begin
                        reg_read_value[7:0] <= {6'h0, Trigger_Delay[9:8]};
                        reg_RBCP_ACK_read1 <= 1'b1;
                    end                    
                32'h27 : 
                    begin
                        reg_read_value[7:0] <= Trigger_Delay[7:0];
                        reg_RBCP_ACK_read1 <= 1'b1;
                    end                     
                32'h27 : 
                    begin
                        reg_read_value[7:0] <= {6'h0, Window_Size[9:8]};
                        reg_RBCP_ACK_read1 <= 1'b1;
                    end                    
                32'h28 : 
                    begin
                        reg_read_value[7:0] <= Window_Size[7:0];
                        reg_RBCP_ACK_read1 <= 1'b1;
                    end 
                32'd256 :
                    begin
                        reg_read_value[7:0] <= TX_data[7:0];
                        reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd257 :
                        begin
                            reg_read_value[7:0] <= TX_data[15:8];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd258 :
                        begin
                            reg_read_value[7:0] <= TX_data[23:16];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd259 :
                        begin
                            reg_read_value[7:0] <= TX_data[31:24];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd260 :
                        begin
                            reg_read_value[7:0] <= TX_data[39:32];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd261 :
                        begin
                            reg_read_value[7:0] <= TX_data[47:40];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd262 :
                        begin
                            reg_read_value[7:0] <= TX_data[55:48];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd263 :
                        begin
                            reg_read_value[7:0] <= TX_data[63:56];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd264 :
                        begin
                            reg_read_value[7:0] <= TX_data[71:64];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd265 :
                        begin
                            reg_read_value[7:0] <= TX_data[79:72];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd266 :
                        begin
                            reg_read_value[7:0] <= TX_data[87:80];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd267 :
                        begin
                            reg_read_value[7:0] <= TX_data[95:88];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd268 :
                        begin
                            reg_read_value[7:0] <= TX_data[103:96];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd269 :
                        begin
                            reg_read_value[7:0] <= TX_data[111:104];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd270 :
                        begin
                            reg_read_value[7:0] <= TX_data[119:112];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd271 :
                        begin
                            reg_read_value[7:0] <= TX_data[127:120];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd272 :
                        begin
                            reg_read_value[7:0] <= TX_data[135:128];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd273 :
                        begin
                            reg_read_value[7:0] <= TX_data[143:136];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd274 :
                        begin
                            reg_read_value[7:0] <= TX_data[151:144];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd275 :
                        begin
                            reg_read_value[7:0] <= TX_data[159:152];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd276 :
                        begin
                            reg_read_value[7:0] <= TX_data[167:160];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd277 :
                        begin
                            reg_read_value[7:0] <= TX_data[175:168];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd278 :
                        begin
                            reg_read_value[7:0] <= TX_data[183:176];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd279 :
                        begin
                            reg_read_value[7:0] <= TX_data[191:184];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd280 :
                        begin
                            reg_read_value[7:0] <= TX_data[199:192];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd281 :
                        begin
                            reg_read_value[7:0] <= TX_data[207:200];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd282 :
                        begin
                            reg_read_value[7:0] <= TX_data[215:208];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd283 :
                        begin
                            reg_read_value[7:0] <= TX_data[223:216];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd284 :
                        begin
                            reg_read_value[7:0] <= TX_data[231:224];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd285 :
                        begin
                            reg_read_value[7:0] <= TX_data[239:232];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd286 :
                        begin
                            reg_read_value[7:0] <= TX_data[247:240];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd287 :
                        begin
                            reg_read_value[7:0] <= TX_data[255:248];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd288 :
                        begin
                            reg_read_value[7:0] <= TX_data[263:256];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd289 :
                        begin
                            reg_read_value[7:0] <= TX_data[271:264];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd290 :
                        begin
                            reg_read_value[7:0] <= TX_data[279:272];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd291 :
                        begin
                            reg_read_value[7:0] <= TX_data[287:280];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd292 :
                        begin
                            reg_read_value[7:0] <= TX_data[295:288];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd293 :
                        begin
                            reg_read_value[7:0] <= TX_data[303:296];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd294 :
                        begin
                            reg_read_value[7:0] <= TX_data[311:304];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd295 :
                        begin
                            reg_read_value[7:0] <= TX_data[319:312];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd296 :
                        begin
                            reg_read_value[7:0] <= TX_data[327:320];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd297 :
                        begin
                            reg_read_value[7:0] <= TX_data[335:328];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd298 :
                        begin
                            reg_read_value[7:0] <= TX_data[343:336];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd299 :
                        begin
                            reg_read_value[7:0] <= TX_data[351:344];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd300 :
                        begin
                            reg_read_value[7:0] <= TX_data[359:352];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd301 :
                        begin
                            reg_read_value[7:0] <= TX_data[367:360];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd302 :
                        begin
                            reg_read_value[7:0] <= TX_data[375:368];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd303 :
                        begin
                            reg_read_value[7:0] <= TX_data[383:376];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd304 :
                        begin
                            reg_read_value[7:0] <= TX_data[391:384];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd305 :
                        begin
                            reg_read_value[7:0] <= TX_data[399:392];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd306 :
                        begin
                            reg_read_value[7:0] <= TX_data[407:400];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd307 :
                        begin
                            reg_read_value[7:0] <= TX_data[415:408];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd308 :
                        begin
                            reg_read_value[7:0] <= TX_data[423:416];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd309 :
                        begin
                            reg_read_value[7:0] <= TX_data[431:424];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd310 :
                        begin
                            reg_read_value[7:0] <= TX_data[439:432];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd311 :
                        begin
                            reg_read_value[7:0] <= TX_data[447:440];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd312 :
                        begin
                            reg_read_value[7:0] <= TX_data[455:448];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd313 :
                        begin
                            reg_read_value[7:0] <= TX_data[463:456];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd314 :
                        begin
                            reg_read_value[7:0] <= TX_data[471:464];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd315 :
                        begin
                            reg_read_value[7:0] <= TX_data[479:472];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd316 :
                        begin
                            reg_read_value[7:0] <= TX_data[487:480];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd317 :
                        begin
                            reg_read_value[7:0] <= TX_data[495:488];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd318 :
                        begin
                            reg_read_value[7:0] <= TX_data[503:496];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd319 :
                        begin
                            reg_read_value[7:0] <= TX_data[511:504];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd320 :
                        begin
                            reg_read_value[7:0] <= TX_data[519:512];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd321 :
                        begin
                            reg_read_value[7:0] <= TX_data[527:520];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd322 :
                        begin
                            reg_read_value[7:0] <= TX_data[535:528];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd323 :
                        begin
                            reg_read_value[7:0] <= TX_data[543:536];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd324 :
                        begin
                            reg_read_value[7:0] <= TX_data[551:544];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd325 :
                        begin
                            reg_read_value[7:0] <= TX_data[559:552];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd326 :
                        begin
                            reg_read_value[7:0] <= TX_data[567:560];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd327 :
                        begin
                            reg_read_value[7:0] <= TX_data[575:568];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd328 :
                        begin
                            reg_read_value[7:0] <= TX_data[583:576];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd329 :
                        begin
                            reg_read_value[7:0] <= TX_data[591:584];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd330 :
                        begin
                            reg_read_value[7:0] <= TX_data[599:592];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd331 :
                        begin
                            reg_read_value[7:0] <= TX_data[607:600];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd332 :
                        begin
                            reg_read_value[7:0] <= TX_data[615:608];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd333 :
                        begin
                            reg_read_value[7:0] <= TX_data[623:616];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd334 :
                        begin
                            reg_read_value[7:0] <= TX_data[631:624];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd335 :
                        begin
                            reg_read_value[7:0] <= TX_data[639:632];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd336 :
                        begin
                            reg_read_value[7:0] <= TX_data[647:640];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd337 :
                        begin
                            reg_read_value[7:0] <= TX_data[655:648];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd338 :
                        begin
                            reg_read_value[7:0] <= TX_data[663:656];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd339 :
                        begin
                            reg_read_value[7:0] <= TX_data[671:664];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd340 :
                        begin
                            reg_read_value[7:0] <= TX_data[679:672];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd341 :
                        begin
                            reg_read_value[7:0] <= TX_data[687:680];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd342 :
                        begin
                            reg_read_value[7:0] <= TX_data[695:688];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd343 :
                        begin
                            reg_read_value[7:0] <= TX_data[703:696];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd344 :
                        begin
                            reg_read_value[7:0] <= TX_data[711:704];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd345 :
                        begin
                            reg_read_value[7:0] <= TX_data[719:712];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd346 :
                        begin
                            reg_read_value[7:0] <= TX_data[727:720];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd347 :
                        begin
                            reg_read_value[7:0] <= TX_data[735:728];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd348 :
                        begin
                            reg_read_value[7:0] <= TX_data[743:736];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd349 :
                        begin
                            reg_read_value[7:0] <= TX_data[751:744];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd350 :
                        begin
                            reg_read_value[7:0] <= TX_data[759:752];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd351 :
                        begin
                            reg_read_value[7:0] <= TX_data[767:760];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd352 :
                        begin
                            reg_read_value[7:0] <= TX_data[775:768];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd353 :
                        begin
                            reg_read_value[7:0] <= TX_data[783:776];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd354 :
                        begin
                            reg_read_value[7:0] <= TX_data[791:784];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd355 :
                        begin
                            reg_read_value[7:0] <= TX_data[799:792];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd356 :
                        begin
                            reg_read_value[7:0] <= TX_data[807:800];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd357 :
                        begin
                            reg_read_value[7:0] <= TX_data[815:808];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd358 :
                        begin
                            reg_read_value[7:0] <= TX_data[823:816];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd359 :
                        begin
                            reg_read_value[7:0] <= TX_data[831:824];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd360 :
                        begin
                            reg_read_value[7:0] <= TX_data[839:832];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd361 :
                        begin
                            reg_read_value[7:0] <= TX_data[847:840];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd362 :
                        begin
                            reg_read_value[7:0] <= TX_data[855:848];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd363 :
                        begin
                            reg_read_value[7:0] <= TX_data[863:856];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd364 :
                        begin
                            reg_read_value[7:0] <= TX_data[871:864];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd365 :
                        begin
                            reg_read_value[7:0] <= TX_data[879:872];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd366 :
                        begin
                            reg_read_value[7:0] <= TX_data[887:880];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd367 :
                        begin
                            reg_read_value[7:0] <= TX_data[895:888];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd368 :
                        begin
                            reg_read_value[7:0] <= TX_data[903:896];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd369 :
                        begin
                            reg_read_value[7:0] <= TX_data[911:904];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd370 :
                        begin
                            reg_read_value[7:0] <= TX_data[919:912];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd371 :
                        begin
                            reg_read_value[7:0] <= TX_data[927:920];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd372 :
                        begin
                            reg_read_value[7:0] <= TX_data[935:928];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd373 :
                        begin
                            reg_read_value[7:0] <= TX_data[943:936];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd374 :
                        begin
                            reg_read_value[7:0] <= TX_data[951:944];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd375 :
                        begin
                            reg_read_value[7:0] <= TX_data[959:952];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd376 :
                        begin
                            reg_read_value[7:0] <= TX_data[967:960];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd377 :
                        begin
                            reg_read_value[7:0] <= TX_data[975:968];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd378 :
                        begin
                            reg_read_value[7:0] <= TX_data[983:976];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd379 :
                        begin
                            reg_read_value[7:0] <= TX_data[991:984];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd380 :
                        begin
                            reg_read_value[7:0] <= TX_data[999:992];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd381 :
                        begin
                            reg_read_value[7:0] <= TX_data[1007:1000];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd382 :
                        begin
                            reg_read_value[7:0] <= TX_data[1015:1008];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd383 :
                        begin
                            reg_read_value[7:0] <= TX_data[1023:1016];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd384 :
                        begin
                            reg_read_value[7:0] <= TX_data[1031:1024];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd385 :
                        begin
                            reg_read_value[7:0] <= TX_data[1039:1032];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd386 :
                        begin
                            reg_read_value[7:0] <= TX_data[1047:1040];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd387 :
                        begin
                            reg_read_value[7:0] <= TX_data[1055:1048];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd388 :
                        begin
                            reg_read_value[7:0] <= TX_data[1063:1056];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd389 :
                        begin
                            reg_read_value[7:0] <= TX_data[1071:1064];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd390 :
                        begin
                            reg_read_value[7:0] <= TX_data[1079:1072];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd391 :
                        begin
                            reg_read_value[7:0] <= TX_data[1087:1080];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd392 :
                        begin
                            reg_read_value[7:0] <= TX_data[1095:1088];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd393 :
                        begin
                            reg_read_value[7:0] <= TX_data[1103:1096];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd394 :
                        begin
                            reg_read_value[7:0] <= TX_data[1111:1104];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd395 :
                        begin
                            reg_read_value[7:0] <= TX_data[1119:1112];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd396 :
                        begin
                            reg_read_value[7:0] <= TX_data[1127:1120];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd397 :
                        begin
                            reg_read_value[7:0] <= TX_data[1135:1128];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd398 :
                        begin
                            reg_read_value[7:0] <= TX_data[1143:1136];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd399 :
                        begin
                            reg_read_value[7:0] <= TX_data[1151:1144];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd400 :
                        begin
                            reg_read_value[7:0] <= TX_data[1159:1152];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd401 :
                        begin
                            reg_read_value[7:0] <= TX_data[1167:1160];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd402 :
                        begin
                            reg_read_value[7:0] <= TX_data[1175:1168];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd403 :
                        begin
                            reg_read_value[7:0] <= TX_data[1183:1176];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd404 :
                        begin
                            reg_read_value[7:0] <= TX_data[1191:1184];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd405 :
                        begin
                            reg_read_value[7:0] <= TX_data[1199:1192];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd406 :
                        begin
                            reg_read_value[7:0] <= TX_data[1207:1200];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd407 :
                        begin
                            reg_read_value[7:0] <= TX_data[1215:1208];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd408 :
                        begin
                            reg_read_value[7:0] <= TX_data[1223:1216];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd409 :
                        begin
                            reg_read_value[7:0] <= TX_data[1231:1224];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd410 :
                        begin
                            reg_read_value[7:0] <= TX_data[1239:1232];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd411 :
                        begin
                            reg_read_value[7:0] <= TX_data[1247:1240];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd412 :
                        begin
                            reg_read_value[7:0] <= TX_data[1255:1248];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd413 :
                        begin
                            reg_read_value[7:0] <= TX_data[1263:1256];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd414 :
                        begin
                            reg_read_value[7:0] <= TX_data[1271:1264];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd415 :
                        begin
                            reg_read_value[7:0] <= TX_data[1279:1272];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd416 :
                        begin
                            reg_read_value[7:0] <= TX_data[1287:1280];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd417 :
                        begin
                            reg_read_value[7:0] <= TX_data[1295:1288];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd418 :
                        begin
                            reg_read_value[7:0] <= TX_data[1303:1296];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd419 :
                        begin
                            reg_read_value[7:0] <= TX_data[1311:1304];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd420 :
                        begin
                            reg_read_value[7:0] <= TX_data[1319:1312];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd421 :
                        begin
                            reg_read_value[7:0] <= TX_data[1327:1320];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd422 :
                        begin
                            reg_read_value[7:0] <= TX_data[1335:1328];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd423 :
                        begin
                            reg_read_value[7:0] <= TX_data[1343:1336];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd424 :
                        begin
                            reg_read_value[7:0] <= TX_data[1351:1344];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd425 :
                        begin
                            reg_read_value[7:0] <= TX_data[1359:1352];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd426 :
                        begin
                            reg_read_value[7:0] <= TX_data[1367:1360];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd427 :
                        begin
                            reg_read_value[7:0] <= TX_data[1375:1368];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd428 :
                        begin
                            reg_read_value[7:0] <= TX_data[1383:1376];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd429 :
                        begin
                            reg_read_value[7:0] <= TX_data[1391:1384];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd430 :
                        begin
                            reg_read_value[7:0] <= TX_data[1399:1392];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd431 :
                        begin
                            reg_read_value[7:0] <= TX_data[1407:1400];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd432 :
                        begin
                            reg_read_value[7:0] <= TX_data[1415:1408];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd433 :
                        begin
                            reg_read_value[7:0] <= TX_data[1423:1416];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd434 :
                        begin
                            reg_read_value[7:0] <= TX_data[1431:1424];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd435 :
                        begin
                            reg_read_value[7:0] <= TX_data[1439:1432];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd436 :
                        begin
                            reg_read_value[7:0] <= TX_data[1447:1440];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd437 :
                        begin
                            reg_read_value[7:0] <= TX_data[1455:1448];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd438 :
                        begin
                            reg_read_value[7:0] <= TX_data[1463:1456];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd439 :
                        begin
                            reg_read_value[7:0] <= TX_data[1471:1464];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd440 :
                        begin
                            reg_read_value[7:0] <= TX_data[1479:1472];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd441 :
                        begin
                            reg_read_value[7:0] <= TX_data[1487:1480];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd442 :
                        begin
                            reg_read_value[7:0] <= TX_data[1495:1488];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd443 :
                        begin
                            reg_read_value[7:0] <= TX_data[1503:1496];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd444 :
                        begin
                            reg_read_value[7:0] <= TX_data[1511:1504];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd445 :
                        begin
                            reg_read_value[7:0] <= TX_data[1519:1512];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd446 :
                        begin
                            reg_read_value[7:0] <= TX_data[1527:1520];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd447 :
                        begin
                            reg_read_value[7:0] <= TX_data[1535:1528];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd448 :
                        begin
                            reg_read_value[7:0] <= TX_data[1543:1536];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd449 :
                        begin
                            reg_read_value[7:0] <= TX_data[1551:1544];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd450 :
                        begin
                            reg_read_value[7:0] <= TX_data[1559:1552];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd451 :
                        begin
                            reg_read_value[7:0] <= TX_data[1567:1560];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd452 :
                        begin
                            reg_read_value[7:0] <= TX_data[1575:1568];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd453 :
                        begin
                            reg_read_value[7:0] <= TX_data[1583:1576];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd454 :
                        begin
                            reg_read_value[7:0] <= TX_data[1591:1584];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd455 :
                        begin
                            reg_read_value[7:0] <= TX_data[1599:1592];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd456 :
                        begin
                            reg_read_value[7:0] <= TX_data[1607:1600];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd457 :
                        begin
                            reg_read_value[7:0] <= TX_data[1615:1608];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd458 :
                        begin
                            reg_read_value[7:0] <= TX_data[1623:1616];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd459 :
                        begin
                            reg_read_value[7:0] <= TX_data[1631:1624];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd460 :
                        begin
                            reg_read_value[7:0] <= TX_data[1639:1632];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd461 :
                        begin
                            reg_read_value[7:0] <= TX_data[1647:1640];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd462 :
                        begin
                            reg_read_value[7:0] <= TX_data[1655:1648];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd463 :
                        begin
                            reg_read_value[7:0] <= TX_data[1663:1656];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd464 :
                        begin
                            reg_read_value[7:0] <= TX_data[1671:1664];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd465 :
                        begin
                            reg_read_value[7:0] <= TX_data[1679:1672];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd466 :
                        begin
                            reg_read_value[7:0] <= TX_data[1687:1680];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd467 :
                        begin
                            reg_read_value[7:0] <= TX_data[1695:1688];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd468 :
                        begin
                            reg_read_value[7:0] <= TX_data[1703:1696];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd469 :
                        begin
                            reg_read_value[7:0] <= TX_data[1711:1704];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd470 :
                        begin
                            reg_read_value[7:0] <= TX_data[1719:1712];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd471 :
                        begin
                            reg_read_value[7:0] <= TX_data[1727:1720];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd472 :
                        begin
                            reg_read_value[7:0] <= TX_data[1735:1728];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd473 :
                        begin
                            reg_read_value[7:0] <= TX_data[1743:1736];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd474 :
                        begin
                            reg_read_value[7:0] <= TX_data[1751:1744];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd475 :
                        begin
                            reg_read_value[7:0] <= TX_data[1759:1752];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd476 :
                        begin
                            reg_read_value[7:0] <= TX_data[1767:1760];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd477 :
                        begin
                            reg_read_value[7:0] <= TX_data[1775:1768];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd478 :
                        begin
                            reg_read_value[7:0] <= TX_data[1783:1776];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd479 :
                        begin
                            reg_read_value[7:0] <= TX_data[1791:1784];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd480 :
                        begin
                            reg_read_value[7:0] <= TX_data[1799:1792];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd481 :
                        begin
                            reg_read_value[7:0] <= TX_data[1807:1800];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd482 :
                        begin
                            reg_read_value[7:0] <= TX_data[1815:1808];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd483 :
                        begin
                            reg_read_value[7:0] <= TX_data[1823:1816];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd484 :
                        begin
                            reg_read_value[7:0] <= TX_data[1831:1824];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd485 :
                        begin
                            reg_read_value[7:0] <= TX_data[1839:1832];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd486 :
                        begin
                            reg_read_value[7:0] <= TX_data[1847:1840];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd487 :
                        begin
                            reg_read_value[7:0] <= TX_data[1855:1848];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd488 :
                        begin
                            reg_read_value[7:0] <= TX_data[1863:1856];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd489 :
                        begin
                            reg_read_value[7:0] <= TX_data[1871:1864];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd490 :
                        begin
                            reg_read_value[7:0] <= TX_data[1879:1872];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd491 :
                        begin
                            reg_read_value[7:0] <= TX_data[1887:1880];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd492 :
                        begin
                            reg_read_value[7:0] <= TX_data[1895:1888];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd493 :
                        begin
                            reg_read_value[7:0] <= TX_data[1903:1896];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd494 :
                        begin
                            reg_read_value[7:0] <= TX_data[1911:1904];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd495 :
                        begin
                            reg_read_value[7:0] <= TX_data[1919:1912];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd496 :
                        begin
                            reg_read_value[7:0] <= TX_data[1927:1920];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd497 :
                        begin
                            reg_read_value[7:0] <= TX_data[1935:1928];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd498 :
                        begin
                            reg_read_value[7:0] <= TX_data[1943:1936];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd499 :
                        begin
                            reg_read_value[7:0] <= TX_data[1951:1944];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd500 :
                        begin
                            reg_read_value[7:0] <= TX_data[1959:1952];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd501 :
                        begin
                            reg_read_value[7:0] <= TX_data[1967:1960];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd502 :
                        begin
                            reg_read_value[7:0] <= TX_data[1975:1968];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd503 :
                        begin
                            reg_read_value[7:0] <= TX_data[1983:1976];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd504 :
                        begin
                            reg_read_value[7:0] <= TX_data[1991:1984];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd505 :
                        begin
                            reg_read_value[7:0] <= TX_data[1999:1992];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd506 :
                        begin
                            reg_read_value[7:0] <= TX_data[2007:2000];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd507 :
                        begin
                            reg_read_value[7:0] <= TX_data[2015:2008];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd508 :
                        begin
                            reg_read_value[7:0] <= TX_data[2023:2016];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd509 :
                        begin
                            reg_read_value[7:0] <= TX_data[2031:2024];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd510 :
                        begin
                            reg_read_value[7:0] <= TX_data[2039:2032];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end
                    32'd511 :
                        begin
                            reg_read_value[7:0] <= TX_data[2047:2040];
                            reg_RBCP_ACK_read1 <= 1'b1;
                        end



                default :
					begin
						reg_read_value[7:0] <= 8'h0;
						reg_RBCP_ACK_read1 <= 1'b0;
					end
			endcase
		end
		else begin
			reg_read_value[7:0] <= 8'h0;
			reg_RBCP_ACK_read1 <= 1'b0;
		end
	end



	assign RBCP_ACK_read = reg_RBCP_ACK_read1;
	assign RBCP_RD[7:0] = reg_read_value[7:0] ;

endmodule
