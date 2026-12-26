# Single TT view for initial bring-up only. No extracted RC model supplied.
source [file join $CAD_ROOT config.tcl]
create_library_set -name ls_tt -timing [list $STD_LIB $MEM_LIB]
create_rc_corner -name rc_tt -T 25
create_delay_corner -name dc_tt -library_set ls_tt -rc_corner rc_tt
create_constraint_mode -name functional -sdc_files [list [file join $OUT top_riscv_map.sdc]]
create_analysis_view -name av_tt -constraint_mode functional -delay_corner dc_tt
set_analysis_view -setup [list av_tt] -hold [list av_tt]
