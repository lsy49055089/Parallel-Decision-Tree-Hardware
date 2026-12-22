# From repository root:
# vivado -mode batch -source parallel-decision-tree/scripts/synth.tcl -tclargs parallel_un3 13.10 xc7a35tcpg236-1
# Repeat using single_un. Clock-constrained internal paths only; no board I/O
# constraints or implementation timing is claimed. Outputs go to build/.
set project_dir [file normalize [file join [file dirname [info script]] ..]]
set top [lindex $argv 0]
if {$top ni {parallel_un3 single_un}} { error "top must be parallel_un3 or single_un" }
set period [lindex $argv 1]
if {$period eq ""} { set period 13.10 }
set part [lindex $argv 2]
if {$part eq ""} { set part xc7a35tcpg236-1 }
set out_dir [file join $project_dir build synth_$top]
file mkdir $out_dir
create_project -in_memory -part $part
foreach dir {core parallel sequential synth} {
    read_verilog [glob [file join $project_dir rtl $dir *.v]]
}
set xdc [file join $out_dir clock.xdc]
set fh [open $xdc w]
puts $fh "create_clock -name sys_clk -period $period \[get_ports clock\]"
close $fh
read_xdc $xdc
# Same no-debug single-vector top interface for synthesis.
set synth_top "${top}_synth"
synth_design -top $synth_top -part $part -generic {PAPER_TREE=1}
report_utilization -file [file join $out_dir utilization.rpt]
report_timing_summary -delay_type min_max -file [file join $out_dir timing_summary.rpt]
report_timing -delay_type max -max_paths 10 -file [file join $out_dir critical_paths.rpt]
write_checkpoint -force [file join $out_dir post_synth.dcp]
# WNS is a measured slack at the selected period, not a proven Fmax.
set worst [get_timing_paths -delay_type max -max_paths 1]
if {[llength $worst]} { puts "POST_SYNTH $top period=$period ns WNS=[get_property SLACK [lindex $worst 0]] ns" }
