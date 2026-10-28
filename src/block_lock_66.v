// 64b66b block lock (IEEE 802.3 Cl.49 style)
// A sync header is valid when it is 01 or 10 (hdr[0] ^ hdr[1]).
// Unlocked: every invalid header issues one slip pulse to the gearbox and the
//   next word is skipped; LOCK_CNT consecutive valid headers declare lock.
// Locked: BAD_MAX invalid headers within a WIN_CNT-word window drop the lock.
`timescale 1ns / 1ps
module block_lock_66 #(
    parameter integer LOCK_CNT = 64,
    parameter integer WIN_CNT  = 64,
    parameter integer BAD_MAX  = 16
) (
    input  wire       clk,
    input  wire       rst,
    input  wire       valid,        // word66_valid from the gearbox
    input  wire [1:0] hdr,          // word66[1:0]
    output reg        slip,         // 1-cycle pulse to the gearbox
    output reg        block_lock
);
    localparam integer CW = $clog2((LOCK_CNT > WIN_CNT ? LOCK_CNT : WIN_CNT) + 1);

    wire hdr_ok = hdr[0] ^ hdr[1];

    reg [CW-1:0] good_cnt;     // consecutive valid headers (unlocked)
    reg [CW-1:0] win_cnt;      // words in the current window (locked)
    reg [CW-1:0] bad_cnt;      // invalid headers in the current window (locked)
    reg          skip;         // ignore the first word after a slip

    always @(posedge clk) begin
        if (rst) begin
            slip       <= 1'b0;
            block_lock <= 1'b0;
            good_cnt   <= 0;
            win_cnt    <= 0;
            bad_cnt    <= 0;
            skip       <= 1'b0;
        end else begin
            slip <= 1'b0;
            if (valid) begin
                if (!block_lock) begin
                    if (skip) begin
                        skip <= 1'b0;
                    end else if (!hdr_ok) begin
                        slip     <= 1'b1;
                        skip     <= 1'b1;
                        good_cnt <= 0;
                    end else if (good_cnt == LOCK_CNT - 1) begin
                        block_lock <= 1'b1;
                        good_cnt   <= 0;
                        win_cnt    <= 0;
                        bad_cnt    <= 0;
                    end else begin
                        good_cnt <= good_cnt + 1'b1;
                    end
                end else begin
                    if (!hdr_ok && bad_cnt == BAD_MAX - 1) begin
                        block_lock <= 1'b0;
                    end else if (win_cnt == WIN_CNT - 1) begin
                        win_cnt <= 0;
                        bad_cnt <= 0;
                    end else begin
                        win_cnt <= win_cnt + 1'b1;
                        bad_cnt <= bad_cnt + {{(CW-1){1'b0}}, ~hdr_ok};
                    end
                end
            end
        end
    end
endmodule
