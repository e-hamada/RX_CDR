`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/25/2020 07:32:20 PM
// Design Name: 
// Module Name: Counter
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


module Counter(
        input   SYSCLK,
        input   RST,
        input   dataupdate,
        output [6:0]    Timestamp
    );
    
    
    reg [6:0] reg_Timestamp;
    
    always@(posedge SYSCLK or posedge RST)begin
        if(RST)begin
            reg_Timestamp[6:0] <= 7'h0;
        end
        else if(dataupdate)begin
            reg_Timestamp[6:0] <= reg_Timestamp[6:0] + 1'b1;
        end
    end
    
    assign Timestamp[6:0] = reg_Timestamp[6:0];
    
endmodule
