// 64b66b payload descrambler, self-synchronous 1 + x^39 + x^58
// SCR_ORDER = 0: the ASIC scrambled in transmit order (descramble in receive order)
// SCR_ORDER = 1: the ASIC scrambled the 64bit word from bit0 to bit63
// Output word: data[63] is the first received bit (MSB first on the line).
// Output starts from the 2nd word after lock (the 1st word only fills the history).
`timescale 1ns / 1ps
module descrambler_64 #(
    parameter integer SCR_ORDER = 0
) (
    input  wire        clk,
    input  wire        rst,
    input  wire        lock,          // block_lock
    input  wire        in_valid,      // word66_valid
    input  wire [63:0] in_payload,    // word66[65:2], [0] = first received
    input  wire [1:0]  in_hdr,        // word66[1:0]
    output reg         out_valid,
    output reg  [63:0] out_data,
    output reg  [1:0]  out_hdr
);
    // payload in scrambler order: s[0] was scrambled first
    wire [63:0] s;
    genvar i;
    generate
        for (i = 0; i < 64; i = i + 1) begin : g_order
            assign s[i] = (SCR_ORDER == 0) ? in_payload[i] : in_payload[63 - i];
        end
    endgenerate

    // x[0..57] = previous 58 scrambled bits (oldest first), x[58..121] = s
    reg  [57:0]  hist;
    wire [121:0] x = {s, hist};

    // d[i] = s[i] ^ s[i-39] ^ s[i-58]
    wire [63:0] d;
    generate
        for (i = 0; i < 64; i = i + 1) begin : g_dsc
            assign d[i] = x[i + 58] ^ x[i + 19] ^ x[i];
        end
    endgenerate

    // back to the word: data[63] = first received bit
    wire [63:0] data;
    generate
        for (i = 0; i < 64; i = i + 1) begin : g_out
            if (SCR_ORDER == 0) begin : g_rx
                assign data[63 - i] = d[i];
            end else begin : g_word
                assign data[i] = d[i];
            end
        end
    endgenerate

    reg primed;   // hist holds the previous locked word

    always @(posedge clk) begin
        if (rst || !lock) begin
            out_valid <= 1'b0;
            primed    <= 1'b0;
        end else begin
            out_valid <= in_valid & primed;
            if (in_valid) begin
                hist     <= x[121:64];
                primed   <= 1'b1;
                out_data <= data;
                out_hdr  <= in_hdr;
            end
        end
    end
endmodule
