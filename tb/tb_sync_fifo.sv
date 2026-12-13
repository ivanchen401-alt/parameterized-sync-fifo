`timescale 1ns/1ps
module tb_sync_fifo;
    localparam int W = 8, D = 4;
    logic clk = 0, rst_n = 0, wr_en = 0, rd_en = 0;
    logic [W-1:0] wr_data = 0, rd_data;
    logic full, almost_full, empty, almost_empty;
    logic [$clog2(D):0] count;

    sync_fifo #(.DATA_WIDTH(W), .DEPTH(D), .AF_THRESH(3), .AE_THRESH(1)) dut (.*);
    always #5 clk = ~clk;

    initial begin
        @(posedge clk); @(negedge clk); rst_n = 1; #1;
        if (!empty || !almost_empty || full || almost_full || count !== 0)
            $fatal(1, "Bad post-reset flags");

        // Underflow check
        rd_en = 1; @(posedge clk); #1; rd_en = 0;
        if (!empty || count !== 0) $fatal(1, "Underflow occurred");

        // Fill to 3 (almost_full should assert when count >= 3)
        for (int i = 0; i < 3; i++) begin
            wr_en = 1; wr_data = 8'h10 + i[7:0]; @(posedge clk); #1;
        end
        wr_en = 0;
        if (!almost_full || full || almost_empty || count !== 3)
            $fatal(1, "Expected almost_full at count=3, got count=%0d af=%b", count, almost_full);

        // Fill to 4 (full) and test overflow block
        wr_en = 1; wr_data = 8'h13; @(posedge clk); #1;
        if (!full || count !== 4) $fatal(1, "Expected full at count=4");
        wr_data = 8'hFF; @(posedge clk); #1; wr_en = 0;
        if (!full || count !== 4) $fatal(1, "Overflow modified full FIFO");

        // Simultaneous read + write while full: pops 8'h10, pushes 8'h20, stays full
        #1;
        if (rd_data !== 8'h10) $fatal(1, "Expected 8'h10 before sim R/W, got %h", rd_data);
        wr_en = 1; rd_en = 1; wr_data = 8'h20;
        @(posedge clk); #1;
        wr_en = 0; rd_en = 0;
        if (!full || count !== 4) $fatal(1, "Sim R/W on full should keep count=4, got %0d", count);

        // Drain all 4 items (8'h11, 8'h12, 8'h13, 8'h20) and check order + wrap-around
        begin
            logic [7:0] exp [0:3];
            exp[0] = 8'h11; exp[1] = 8'h12; exp[2] = 8'h13; exp[3] = 8'h20;
            for (int i = 0; i < 4; i++) begin
                #1;
                if (rd_data !== exp[i]) $fatal(1, "Mismatch %0d: exp %h got %h", i, exp[i], rd_data);
                rd_en = 1; @(posedge clk); #1;
            end
            rd_en = 0;
        end
        if (!empty || !almost_empty || count !== 0)
            $fatal(1, "Expected empty after drain, got count=%0d", count);

        $display("PASS: tb_sync_fifo (extended)");
        $finish;
    end
endmodule
