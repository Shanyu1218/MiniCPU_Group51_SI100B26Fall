# Shared only by the two batch scripts. One fresh Vivado process per command.
set root [file dirname [file normalize [info script]]]
if {[llength $argv] != 1 || [lindex $argv 0] ni {smoke result interactive}} {
    error "Choose one target: smoke, result or interactive"
}
set name [lindex $argv 0]
set out [file join $root build $name]
set bit [file join $out $name.bit]
set stamp [file join $out READY]
set rtl [file normalize [file join $root .. RTL]]
set inputs [list $root/ego1.xdc $root/inputs.sv $root/build.tcl $root/common.tcl]
if {$name eq "smoke"} {
    lappend inputs $root/smoke.sv
} else {
    lappend inputs $root/board.sv $rtl/cpu.sv $root/$name.s $root/$name.hex $root/prepare.py $rtl/asm.py
}
proc bytes {path} {
    set f [open $path rb]
    set v [read $f]
    close $f
    return $v
}
