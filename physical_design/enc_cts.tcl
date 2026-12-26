# Set CLK_BUFFERS to actual buffer cell names in your standard-cell library.
if {![info exists CLK_BUFFERS] || [llength $CLK_BUFFERS] == 0} {
    error "Set CLK_BUFFERS to verified clock buffer cell names."
}
set cts_spec [file join $OUT core.ctstch]
createClockTreeSpec -bufferList $CLK_BUFFERS -output $cts_spec
specifyClockTree -file $cts_spec
clockDesign -specFile $cts_spec -outDir [file join $OUT CTS]
timeDesign -postCTS -outDir [file join $OUT postCTS]
saveDesign [file join $OUT cts.enc]
