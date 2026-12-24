source [file join [file dirname [info script]] common.tcl]
if {![file isfile $stamp] || [string trim [bytes $stamp]] ne $name} {
    error "No successful build for $name"
}
foreach src $inputs {
    if {[bytes $src] ne [bytes [file join $out inputs [file tail $src]]]} {
        error "Source changed since build: $src. Rebuild $name"
    }
}
if {![file isfile $bit] || ![file size $bit] || [bytes $bit] ne [bytes $out/inputs/reference.bit]} {
    error "Missing or changed bitstream. Rebuild $name"
}
open_hw_manager
connect_hw_server -url localhost:3121
set targets [get_hw_targets -quiet]
if {[llength $targets]!=1} {error "Connect exactly one JTAG target. Found: $targets"}
current_hw_target [lindex $targets 0]
open_hw_target
set devices [get_hw_devices -quiet]
if {[llength $devices]!=1} {error "Expected one FPGA. Found: $devices"}
set dev [lindex $devices 0]
if {![string equal -nocase [get_property PART $dev] xc7a35t]} {
    error "Expected xc7a35t. Found: [get_property PART $dev]"
}
current_hw_device $dev
refresh_hw_device $dev
puts "Loading $bit into $dev on $targets (volatile configuration only)"
set_property PROGRAM.FILE $bit $dev
program_hw_devices $dev
refresh_hw_device $dev
puts "PROGRAM command complete. Check physical LEDs and reset."
close_hw_target
disconnect_hw_server
close_hw_manager
