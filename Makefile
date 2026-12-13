.PHONY: test clean

test:
	iverilog -g2012 -o tb/tb_sync_fifo.vvp rtl/sync_fifo.sv tb/tb_sync_fifo.sv
	vvp tb/tb_sync_fifo.vvp
	iverilog -g2012 -o tb/tb_sync_fifo_rand.vvp rtl/sync_fifo.sv tb/tb_sync_fifo_rand.sv
	vvp tb/tb_sync_fifo_rand.vvp

clean:
	rm -f tb/*.vvp tb/*.vcd
