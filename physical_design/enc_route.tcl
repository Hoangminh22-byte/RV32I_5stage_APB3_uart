# Source only after PDN, placement, CTS and clock routing are complete.
routeDesign
timeDesign -postRoute -outDir [file join $OUT postRoute]
verifyGeometry -report [file join $OUT geom.rpt]
verifyConnectivity -report [file join $OUT conn.rpt]
report_power -outfile [file join $OUT power.rpt]
saveDesign [file join $OUT routed.enc]
