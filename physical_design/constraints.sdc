# Example targets in ns; replace with actual interface requirements.
create_clock -name core_clk -period 20.0 -waveform {0 10} [get_ports clk]
set_clock_uncertainty 0.2 [get_clocks core_clk]
set_input_delay 2.0 -clock core_clk [get_ports uart_rx]
set_output_delay 2.0 -clock core_clk [get_ports uart_tx]
# rst is asynchronous in the RTL. Define reset release methodology and
# recovery/removal constraints for the real system before sign-off.
