Markdown
# Parameterized Synchronous FIFO (SystemVerilog)

A configurable, synthesizable synchronous FIFO buffer implemented in SystemVerilog (`-g2012`) and verified with Icarus Verilog (`iverilog` / `vvp`) using directed edge-case suites and a 500-cycle constrained-random scoreboard testbench.

## Architecture & Datapath

```text
                 wr_en, wr_data
                       |
                       v
               +---------------+
               |   Write Ctrl  |---> full, almost_full
               +---------------+
                       | wr_ptr (wraps at DEPTH - 1)
                       v
               +---------------+
               |  Memory Array |  [DEPTH x DATA_WIDTH]
               |  mem[0:D-1]   |
               +---------------+
                       | rd_ptr (wraps at DEPTH - 1)
                       v
               +---------------+
               |   Read Ctrl   |---> empty, almost_empty, rd_data
               +---------------+
                       ^
                       |
                 rd_en, clk, rst_n
Key Design Highlights
Full Parameterization: Supports arbitrary DATA_WIDTH and DEPTH (both power-of-2 and non-power-of-2 depths via modulo wrap-around at DEPTH - 1), alongside configurable AF_THRESH (almost_full) and AE_THRESH (almost_empty) thresholds.

Unambiguous Occupancy Tracking: Uses an (ADDR_WIDTH + 1)-bit count register (0 to DEPTH) rather than relying solely on pointer equality, eliminating full-vs.-empty aliasing and driving real-time threshold flags.

Single-Cycle Simultaneous Read/Write & Protection: Guards against underflow (rd_en while empty) and overflow (wr_en while full), while permitting simultaneous push-and-pop (wr_en && rd_en) even when full so throughput is maintained without data loss.

Zero-Latency Head Lookahead: Combinational
