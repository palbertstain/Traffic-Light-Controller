# Clock 50 MHz dari osilator board
create_clock -name clk50 -period 20.000 [get_ports MAX10_CLK1_50]
derive_clock_uncertainty
# Tombol dan switch asinkron (sudah disinkronkan di dalam core/wrapper)
set_false_path -from [get_ports {KEY[*] SW[*]}]
# LED dan 7-segment tidak punya kebutuhan timing
set_false_path -to [get_ports {LEDR[*] HEX0[*] HEX1[*] HEX2[*] HEX3[*] HEX4[*] HEX5[*]}]
