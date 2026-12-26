# Master run script for Encounter 13.10 (trial flow: init -> floorplan -> PDN -> place -> CTS -> route)
# Usage inside encounter:
#   source run_enc.tcl
# Optional overrides before sourcing:
#   set ALLOW_EXAMPLE_PDN 1
#   set CLK_BUFFERS {sky130_fd_sc_hd__clkbuf_2 sky130_fd_sc_hd__clkbuf_4 sky130_fd_sc_hd__clkbuf_8}

set CAD_ROOT [file dirname [file normalize [info script]]]

if {![info exists ALLOW_EXAMPLE_PDN]} {
    set ALLOW_EXAMPLE_PDN 1
}
if {![info exists CLK_BUFFERS]} {
    set CLK_BUFFERS {sky130_fd_sc_hd__clkbuf_2 sky130_fd_sc_hd__clkbuf_4 sky130_fd_sc_hd__clkbuf_8}
}

source [file join $CAD_ROOT enc_init.tcl]
source [file join $CAD_ROOT enc_floorplan.tcl]
source [file join $CAD_ROOT enc_pdn_example.tcl]
source [file join $CAD_ROOT enc_place.tcl]
source [file join $CAD_ROOT enc_cts.tcl]
source [file join $CAD_ROOT enc_route.tcl]

puts "=== Encounter flow finished. Check outputs/postRoute timing and DRC. ==="
puts "=== To export GDS, set STREAM_MAP to a verified Sky130 layer map and run: source enc_stream.tcl ==="
