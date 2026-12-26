# Example only. Review layer names, widths, vias and spacing against your
# Sky130 technology rules before setting ALLOW_EXAMPLE_PDN to 1.
if {![info exists ALLOW_EXAMPLE_PDN] || !$ALLOW_EXAMPLE_PDN} {
    error "Review PDN parameters, then set ALLOW_EXAMPLE_PDN to 1."
}
addRing -type core_rings -follow core \
    -layer {top met5 bottom met5 left met4 right met4} \
    -width 5 -spacing 2 -offset 2 -nets {VDD VSS}
# Place met4 stripes only above the SRAM macros (y >= 485) so they do not
# cross or short SRAM met4 signal pins along the macro top/bottom edges.
addStripe -nets {VDD VSS} -layer met4 -direction vertical \
    -width 3 -spacing 2 -set_to_set_distance 100 -xleft_offset 20 \
    -start_y 485
sroute -connect {blockPin corePin floatingStripe} \
    -nets {VDD VSS} -blockPin useLef
saveDesign [file join $OUT powered.enc]
