// Unit testbench for gearbox_20to66
//  - feeds a known bit stream in 20bit words (bit0 = earliest)
//  - checks every 66bit output against the stream, including after slip pulses
`timescale 1ns / 1ps
module tb_gearbox;
    reg         clk = 1'b0;
    reg         rst = 1'b1;
    reg         slip = 1'b0;
    reg  [19:0] din;
    wire [65:0] dout;
    wire        dout_valid;
    always #15.15 clk = ~clk;   // 33 MHz

    gearbox_20to66 dut (
        .clk(clk), .rst(rst), .din(din), .slip(slip),
        .dout(dout), .dout_valid(dout_valid)
    );

    // reference stream: bit n of a pseudo random sequence
    function stream_bit(input integer n);
        reg [31:0] x;
        begin
            x = n * 32'h9E3779B1;
            stream_bit = x[17] ^ x[29];
        end
    endfunction

    integer word_idx = 0;   // index of 20bit word currently on din
    integer pos      = 0;   // stream position of next expected output bit
    integer nout     = 0;
    integer errors   = 0;
    integer nslip    = 0;
    integer j, k;

    always @* for (j = 0; j < 20; j = j + 1) din[j] = stream_bit(word_idx * 20 + j);

    always @(posedge clk) begin
        if (!rst) word_idx <= word_idx + 1;
        if (!rst && slip) pos = pos + 1;   // slip discards one bit (earliest pending)
        if (dout_valid) begin
            for (k = 0; k < 66; k = k + 1)
                if (dout[k] !== stream_bit(pos + k)) errors = errors + 1;
            pos  = pos + 66;
            nout = nout + 1;
        end
    end

    initial begin
        repeat (3) @(negedge clk);
        rst = 1'b0;
        repeat (100) @(negedge clk);
        repeat (5) begin
            slip = 1'b1; @(negedge clk); slip = 1'b0;
            nslip = nslip + 1;
            repeat (37) @(negedge clk);
        end
        repeat (100) @(negedge clk);
        $display("outputs=%0d slips=%0d bit errors=%0d", nout, nslip, errors);
        if (errors == 0 && nout > 100) $display("*** TEST PASSED ***");
        else                           $display("*** TEST FAILED ***");
        $finish;
    end
endmodule
