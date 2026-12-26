set CAD_ROOT [file dirname [file normalize [info script]]]
source [file join $CAD_ROOT config.tcl]
set netlist [file join $OUT top_riscv_map.v]
if {![file exists $netlist]} {error "Run rc_synth.tcl first: $netlist"}
set init_top_cell top_riscv
set init_verilog [list $netlist]
set init_lef_file [list $TECH_LEF $STD_LEF $MEM_LEF]
set init_mmmc_file [file join $CAD_ROOT mmmc.tcl]
set init_pwr_net {VDD}
set init_gnd_net {VSS}
init_design
puts "SRAM instances in database:"
set memptrs [dbGet -p2 top.insts.cell.name $MEMCELL]
if {$memptrs eq "0x0" || [llength $memptrs] != 2} {
    error "Expected exactly two SRAM instances; inspect mapped netlist and library linking."
}
foreach p $memptrs {puts [dbGet $p.name]}
saveDesign [file join $OUT imported.enc]
