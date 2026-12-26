# Source after routing. Supply verified technology-specific stream map.
if {![info exists STREAM_MAP] || ![file exists $STREAM_MAP]} {
    error "Set STREAM_MAP to a verified Sky130 stream-out layer map."
}
set STD_GDS [file join $STD gds sky130_fd_sc_hd.gds]
if {![file exists $STD_GDS]} {error "Missing standard-cell GDS: $STD_GDS"}
streamOut [file join $OUT top_riscv.gds] -mapFile $STREAM_MAP \
    -merge [list $STD_GDS $MEM_GDS] -units 1000 -mode ALL
