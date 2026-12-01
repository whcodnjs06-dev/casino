# vivado -mode batch -source build.tcl -tclargs <프로젝트 폴더> [bit]
# <프로젝트 폴더>/src 아래의 rtl, tb, constr로 Vivado 프로젝트를 만든다.
set dir [lindex $argv 0]
set make_bit [expr {[lindex $argv 1] eq "bit"}]
set src $dir/src

create_project -force mini_casino $dir/vivado -part xc7s75fgga484-1
add_files [glob $src/rtl/*.v $src/rtl/*.vh]
add_files -fileset constrs_1 $src/constr/top.xdc
add_files -fileset sim_1 [glob $src/tb/*.v $src/tb/*.vh]
set_property file_type "Verilog Header" [get_files *.vh]
set_property top top [current_fileset]
set_property top tb_top [get_filesets sim_1]
set_property -name {xsim.simulate.runtime} -value {all} -objects [get_filesets sim_1]
update_compile_order -fileset sources_1

if {$make_bit} {
    launch_runs impl_1 -to_step write_bitstream -jobs 4
    wait_on_run impl_1
    if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} {
        puts "BUILD FAILED"
        exit 1
    }
    open_run impl_1
    set wns [get_property STATS.WNS [get_runs impl_1]]
    report_drc -file $dir/drc.rpt
    report_utilization -file $dir/utilization.rpt
    report_timing_summary -file $dir/timing.rpt
    puts "BUILD OK  WNS=$wns ns"
}
