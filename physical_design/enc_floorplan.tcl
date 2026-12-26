# Source after enc_init.tcl in the same Encounter session.
# Core height 680 um; 240 um center routing channel between the two SRAM macros.
# Macro size: 479.78 x 397.5 um.
floorPlan -site unithd -s 1300 680 30 30 30 30
set memptrs [dbGet -p2 top.insts.cell.name $MEMCELL]
if {$memptrs eq "0x0" || [llength $memptrs] != 2} {error "Expected two SRAMs"}
set positions {{50 70} {770 70}}
foreach p $memptrs xy $positions {
    set inst [dbGet $p.name]
    puts "Placing $inst at $xy"
    placeInstance $inst [lindex $xy 0] [lindex $xy 1] R0 -fixed
}
# Keep standard cells away from SRAM edges and routing pins.
addHaloToBlock 15 15 15 15 -allMacro
# Keep the channel between the two SRAMs free of standard cells to reduce routing congestion.
createPlaceBlockage -type hard -box {530 70 770 468}
# Connect standard cell supplies, wells and macro supplies.
foreach pin {VPWR VPB vccd1} {
    globalNetConnect VDD -type pgpin -pin $pin -inst * -verbose
}
foreach pin {VGND VNB vssd1} {
    globalNetConnect VSS -type pgpin -pin $pin -inst * -verbose
}
saveDesign [file join $OUT floorplan.enc]
puts "Inspect macro locations, halos and power connectivity. Build PDN before routing."
