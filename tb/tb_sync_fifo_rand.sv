`timescale 1ns/1ps
module tb_sync_fifo_rand;
    localparam int W = 8, D = 8;
    logic clk = 0, rst_n = 0, wr_en = 0, rd_en = 0;
    logic [W-1:0] wr_data = 0, rd_data;
    logic full, almost_full, empty, almost_empty;
    logic [$clog2(D):0] count;

    sync_fifo #(.DATA_WIDTH(W), .DEPTH(D), .AF_THRESH(D-1), .AE_THRESH(1)) dut (.*);
    always #5 clk = ~clk;

    byte ref_q[$];
    int seed = 42;
    bit did_rd, did_wr;
    byte exp_val;

    initial begin
        @(posedge clk); @(negedge clk); rst_n = 1;

        for (int cyc = 0; cyc < 500; cyc++) begin
            @(negedge clk);
            wr_en   = ($urandom(seed) % 100) < 55;
            rd_en   = ($urandom(seed) % 100) < 55;
            wr_data = $urandom(seed) & 8'hFF;

            // Before posedge: if reading from non-empty FIFO, rd_data is current head
            if (rd_en && !empty) begin
                if (ref_q.size() == 0) $fatal(1, "Model underflow at cyc %0d", cyc);
                exp_val = ref_q[0];
                if (rd_data !== exp_val)
                    $fatal(1, "Data mismatch at cyc %0d: exp %h got %h", cyc, exp_val, rd_data);
            end

            did_rd = rd_en && !empty;
            did_wr = wr_en && (!full || rd_en);

            @(posedge clk);
            #1;

            // Update reference queue identically to DUT state transition
            if (did_rd) begin
                void'(ref_q.pop_front());
            end
            if (did_wr) begin
                ref_q.push_back(wr_data);
            end

            if (count !== ref_q.size())
                $fatal(1, "Count mismatch at cyc %0d: dut=%0d ref=%0d", cyc, count, ref_q.size());
            if ((count == 0) !== empty)
                $fatal(1, "Empty flag mismatch at cyc %0d", cyc);
            if ((count == D) !== full)
                $fatal(1, "Full flag mismatch at cyc %0d", cyc);
        end

        // Drain remaining entries
        while (!empty) begin
            @(negedge clk);
            if (ref_q.size() == 0) $fatal(1, "Drain model mismatch");
            exp_val = ref_q[0];
            if (rd_data !== exp_val)
                $fatal(1, "Drain mismatch: exp %h got %h", exp_val, rd_data);
            rd_en = 1;
            @(posedge clk);
            #1;
            rd_en = 0;
            void'(ref_q.pop_front());
        end

        if (ref_q.size() != 0 || count !== 0)
            $fatal(1, "Non-zero residue after drain");

        $display("PASS: tb_sync_fifo_rand (500 random cycles + drain)");
        $finish;
    end
endmodule
