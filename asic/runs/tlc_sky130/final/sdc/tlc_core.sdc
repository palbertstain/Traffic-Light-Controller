###############################################################################
# Created by write_sdc
###############################################################################
current_design tlc_core
###############################################################################
# Timing Constraints
###############################################################################
create_clock -name clk -period 20.0000 [get_ports {clk}]
set_clock_transition 0.1500 [get_clocks {clk}]
set_clock_uncertainty 0.2500 clk
set_propagated_clock [get_clocks {clk}]
set_input_delay 4.0000 -clock [get_clocks {clk}] -add_delay [get_ports {emg_ew}]
set_input_delay 4.0000 -clock [get_clocks {clk}] -add_delay [get_ports {emg_ns}]
set_input_delay 4.0000 -clock [get_clocks {clk}] -add_delay [get_ports {night_mode}]
set_input_delay 4.0000 -clock [get_clocks {clk}] -add_delay [get_ports {rst_n}]
set_output_delay 4.0000 -clock [get_clocks {clk}] -add_delay [get_ports {ew_g}]
set_output_delay 4.0000 -clock [get_clocks {clk}] -add_delay [get_ports {ew_r}]
set_output_delay 4.0000 -clock [get_clocks {clk}] -add_delay [get_ports {ew_y}]
set_output_delay 4.0000 -clock [get_clocks {clk}] -add_delay [get_ports {ns_g}]
set_output_delay 4.0000 -clock [get_clocks {clk}] -add_delay [get_ports {ns_r}]
set_output_delay 4.0000 -clock [get_clocks {clk}] -add_delay [get_ports {ns_y}]
set_output_delay 4.0000 -clock [get_clocks {clk}] -add_delay [get_ports {state_o[0]}]
set_output_delay 4.0000 -clock [get_clocks {clk}] -add_delay [get_ports {state_o[1]}]
set_output_delay 4.0000 -clock [get_clocks {clk}] -add_delay [get_ports {state_o[2]}]
###############################################################################
# Environment
###############################################################################
set_load -pin_load 0.0334 [get_ports {ew_g}]
set_load -pin_load 0.0334 [get_ports {ew_r}]
set_load -pin_load 0.0334 [get_ports {ew_y}]
set_load -pin_load 0.0334 [get_ports {ns_g}]
set_load -pin_load 0.0334 [get_ports {ns_r}]
set_load -pin_load 0.0334 [get_ports {ns_y}]
set_load -pin_load 0.0334 [get_ports {state_o[2]}]
set_load -pin_load 0.0334 [get_ports {state_o[1]}]
set_load -pin_load 0.0334 [get_ports {state_o[0]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin {Y} -input_transition_rise 0.0000 -input_transition_fall 0.0000 [get_ports {clk}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin {Y} -input_transition_rise 0.0000 -input_transition_fall 0.0000 [get_ports {emg_ew}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin {Y} -input_transition_rise 0.0000 -input_transition_fall 0.0000 [get_ports {emg_ns}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin {Y} -input_transition_rise 0.0000 -input_transition_fall 0.0000 [get_ports {night_mode}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin {Y} -input_transition_rise 0.0000 -input_transition_fall 0.0000 [get_ports {rst_n}]
set_timing_derate -early 0.9500
set_timing_derate -late 1.0500
###############################################################################
# Design Rules
###############################################################################
set_max_transition 0.7500 [current_design]
set_max_capacitance 0.2000 [current_design]
set_max_fanout 10.0000 [current_design]
