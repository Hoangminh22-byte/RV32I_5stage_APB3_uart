# VM path setup (no spaces, required by Cadence RC / Encounter 13).
# Override PD_ROOT / PROJECT / CAD_ROOT before sourcing if needed.
if {![info exists PD_ROOT]} {
    set PD_ROOT "/mnt/sda3/Physical_Design"
}
if {![info exists PROJECT]} {
    set PROJECT [file dirname $PD_ROOT]
}
if {![info exists CAD_ROOT]} {
    set CAD_ROOT [file join $PD_ROOT PD]
}
set PDK [file join $PD_ROOT PDK_sky130 libs.ref]
set STD [file join $PDK sky130_fd_sc_hd]
set SRAM [file join $PD_ROOT SRAM views]
set MEMCELL sky130_sram_1kbyte_1rw1r_32x256_8
set STD_LIB [file join $STD lib sky130_fd_sc_hd__tt_025C_1v80.lib]
set MEM_LIB [file join $SRAM lib ${MEMCELL}_TT_1p8V_25C.lib]
set TECH_LEF [file join $STD techlef sky130_fd_sc_hd__nom.tlef]
set STD_LEF [file join $STD lef sky130_fd_sc_hd.lef]
set MEM_LEF [file join $SRAM lef ${MEMCELL}.lef]
set MEM_GDS [file join $SRAM gds ${MEMCELL}.gds]
set OUT [file join $CAD_ROOT outputs]
file mkdir $OUT
foreach f [list $STD_LIB $MEM_LIB $TECH_LEF $STD_LEF $MEM_LEF $MEM_GDS] {
    if {![file exists $f]} {error "Missing input: $f"}
}
