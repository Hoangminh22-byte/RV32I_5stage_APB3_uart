# Source after floorplan and a technology-appropriate PDN script.
# Spread standard cells across the top region and avoid congestion.
setPlaceMode -congEffort high -maxDensity 0.55
placeDesign
timeDesign -preCTS -outDir [file join $OUT preCTS]
saveDesign [file join $OUT placed.enc]
