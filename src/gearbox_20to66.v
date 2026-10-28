// 20bit -> 66bit gearbox
// 33 input words (660 bit) -> 10 output words. Output valid ~10/33 of cycles.
// Bit order: rxdata[0] is the earliest received bit, word66[0] is the earliest bit.
// slip: drop one bit (rising edge pulse) to shift the 66bit boundary by 1 bit.
`timescale 1ns / 1ps
module gearbox_20to66 (
    input  wire        clk,
    input  wire        rst,
    input  wire [19:0] din,
    input  wire        slip,
    output reg  [65:0] dout,
    output reg         dout_valid
);
    reg [127:0] buffer;
    reg [6:0]   cnt;      // number of valid bits in buffer (0..65 between cycles)

    wire [127:0] merged  = buffer | ({108'd0, din} << cnt);
    wire [6:0]   cnt_add = cnt + 7'd20;
    // slip: discard the earliest bit
    wire [127:0] merged2 = slip ? (merged >> 1) : merged;
    wire [6:0]   cnt2    = slip ? (cnt_add - 7'd1) : cnt_add;

    always @(posedge clk) begin
        if (rst) begin
            buffer     <= 128'd0;
            cnt        <= 7'd0;
            dout       <= 66'd0;
            dout_valid <= 1'b0;
        end else if (cnt2 >= 7'd66) begin
            dout       <= merged2[65:0];
            dout_valid <= 1'b1;
            buffer     <= merged2 >> 66;
            cnt        <= cnt2 - 7'd66;
        end else begin
            dout_valid <= 1'b0;
            buffer     <= merged2;
            cnt        <= cnt2;
        end
    end
endmodule
