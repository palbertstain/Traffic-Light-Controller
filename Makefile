# Jalankan dari folder tugas-besar/:  make  (golden model + lint + simulasi)
RTL = rtl/tlc_pkg.sv rtl/sync_2ff.sv rtl/pwm_gen.sv rtl/tlc_core.sv
TB  = tb/tb_tlc_core.sv

all: vectors lint sim

vectors:
	cd golden_model && python3 tlc_model.py

lint:
	verilator --lint-only -Wall $(RTL) --top-module tlc_core

sim:
	mkdir -p sim
	iverilog -g2012 -o sim/tb.vvp $(RTL) $(TB)
	cd sim && vvp -n tb.vvp +VEC=../golden_model/vectors.hex

wave:
	gtkwave sim/tb_tlc_core.vcd &

.PHONY: all vectors lint sim wave

FPGA_TOP = fpga/de10lite/tlc_de10lite_top.sv
fpga-check:
	verilator --lint-only -Wall $(RTL) $(FPGA_TOP) --top-module tlc_de10lite_top
	mkdir -p sim
	iverilog -g2012 -o sim/tb_top.vvp $(RTL) $(FPGA_TOP) tb/tb_de10lite_top.sv
	vvp -n sim/tb_top.vvp

.PHONY: fpga-check
