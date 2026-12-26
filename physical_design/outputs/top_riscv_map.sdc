# ####################################################################

#  Created by Encounter(R) RTL Compiler v12.10-s012_1 on Fri Dec 25 22:11:49 +0600 2026

# ####################################################################

set sdc_version 1.7

set_units -capacitance 1000.0fF
set_units -time 1000.0ps

# Set the current design
current_design top_riscv

create_clock -name "core_clk" -add -period 20.0 -waveform {0.0 10.0} [get_ports clk]
set_clock_gating_check -setup 0.0 
set_input_delay -clock [get_clocks core_clk] -add_delay 2.0 [get_ports uart_rx]
set_output_delay -clock [get_clocks core_clk] -add_delay 2.0 [get_ports uart_tx]
set_wire_load_mode "top"
set_dont_use [get_lib_cells sky130_sram_1kbyte_1rw1r_32x256_8_TT_1p8V_25C_lib/sky130_sram_1kbyte_1rw1r_32x256_8]
set_clock_uncertainty -setup 0.2 [get_clocks core_clk]
set_clock_uncertainty -hold 0.2 [get_clocks core_clk]
