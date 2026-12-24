source [file join [file dirname [info script]] common.tcl]
file mkdir $out
cd $out
# Invalidate an earlier success before touching any build products.
close [open $stamp w]
set part xc7a35tcsg324-1
if {[llength [get_parts -quiet $part]] != 1} {error "Install Artix-7 support: $part"}
file mkdir inputs
foreach src $inputs {file copy -force $src inputs/}
read_verilog -sv inputs/inputs.sv
if {$name eq "smoke"} {
    set top smoke_top
    read_verilog -sv inputs/smoke.sv
} else {
    set top board_top
    file copy -force inputs/$name.hex program.hex
    read_verilog -sv inputs/cpu.sv
    read_verilog -sv inputs/board.sv
}
read_xdc inputs/ego1.xdc
synth_design -top $top -part $part -verilog_define EGO1_XILINX=1
if {[llength [get_ports]] != 26} {error "Wrong number of board ports"}
foreach p [get_ports] {
    if {[get_property PACKAGE_PIN $p] eq "" || [get_property IOSTANDARD $p] ne "LVCMOS33"} {
        error "Missing or incorrect constraint on $p"
    }
}
opt_design
place_design
phys_opt_design
route_design
report_route_status -file route.rpt
report_io -file io.rpt
report_clocks -file clocks.rpt
report_utilization -file utilization.rpt
report_drc -file drc.rpt
report_timing_summary -report_unconstrained -file timing.rpt
check_timing -verbose -file checks.rpt
write_checkpoint -force routed.dcp
if {![llength [get_clocks -quiet sys100]]} {error "No 100 MHz constraint"}
if {$name ne "smoke"} {
    set derived 0
    foreach c [get_clocks] {
        if {abs([get_property PERIOD $c]-40.0)<0.01} {set derived 1}
    }
    if {!$derived} {error "25 MHz MMCM clock missing"}
}
foreach kind {max min} {
    set path [get_timing_paths -delay_type $kind -max_paths 1]
    if {![llength $path]} {error "No $kind path to check"}
    set slack [get_property SLACK $path]
    puts "Worst $kind slack = $slack ns"
    if {![string is double -strict $slack] || $slack<0} {error "Review timing.rpt"}
}
write_bitstream -force $bit
if {![file isfile $bit] || ![file size $bit]} {error "Missing bitstream"}
file copy -force $bit inputs/reference.bit
set f [open $stamp w]
puts $f $name
close $f
puts "BUILT $bit. Check drc.rpt, checks.rpt and timing.rpt before use."
