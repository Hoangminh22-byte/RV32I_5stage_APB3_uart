set CAD_ROOT [file dirname [file normalize [info script]]]
source [file join $CAD_ROOT config.tcl]
set trial [file join $CAD_ROOT rtl]
set files {}
foreach name {add4.v adder.v ALU.v APB_Bridge.v APB_U.v Control_unit.v extend.v Hazard_unit.v mux2.v mux3.v pc.v Reg_32.v reg1.v reg2.v reg3.v reg4.v tang2.v tang3.v tang4.v top_risc.v} {
    lappend files [file join $trial $name]
}
lappend files [file join $trial instruction_mem.v] [file join $trial Data_mem.v] [file join $trial tang1.v]
# The SRAM is resolved from Liberty. Do not read its behavioral Verilog here.
set_attribute library [list $STD_LIB $MEM_LIB] /
foreach f $files {read_hdl -v2001 $f}
elaborate top_riscv
check_design -unresolved
read_sdc [file join $CAD_ROOT constraints.sdc]
synthesize -to_generic
synthesize -to_mapped
report area > [file join $OUT area.rpt]
report timing > [file join $OUT timing.rpt]
report gates > [file join $OUT gates.rpt]
write_hdl -mapped > [file join $OUT top_riscv_map.v]
write_sdc > [file join $OUT top_riscv_map.sdc]
set h [open [file join $OUT top_riscv_map.v] r]
set mapped [read $h]
close $h
set hits [regexp -all -line "^\\s*${MEMCELL}\\s+\\S+\\s*\\(" $mapped]
if {$hits != 2} {
    error "Expected two SRAM instances, found $hits. Inspect library linking and netlist."
}
puts "Found two SRAM instances. Confirm instance types in the mapped netlist."
