set script_dir [file dirname [file normalize [info script]]]
set proj_dir   [file normalize "$script_dir/.."]
set boot_bin   "$proj_dir/output/BOOT.bin"
set fsbl_elf   "$proj_dir/output/fsbl.elf"

puts "======================================================================"
puts "  CONNECTING TO HARDWARE MANAGER AND PROGRAMMING 32MB QSPI FLASH"
puts "======================================================================"

open_hw_manager
connect_hw_server -url localhost:3121 -allow_non_jtag
current_hw_target [get_hw_targets -quiet]
open_hw_target

set device [get_hw_devices -quiet xczu7ev*]
if {$device eq ""} {
    set device [lindex [get_hw_devices] 0]
}
current_hw_device $device
refresh_hw_device $device

puts "INFO: Adding Configuration Memory Device mt25qu256-qspi-x4-single..."
set cfgmem [create_hw_cfgmem -hw_device $device [lindex [get_cfgmem_parts {mt25qu256-qspi-x4-single}] 0]]
set_property PROGRAM.BLANK_CHECK  1 $cfgmem
set_property PROGRAM.ERASE        1 $cfgmem
set_property PROGRAM.CFG_PROGRAM  1 $cfgmem
set_property PROGRAM.VERIFY       1 $cfgmem
set_property PROGRAM.CHECKSUM     0 $cfgmem

set_property PROGRAM.ADDRESS_RANGE  {use_file} $cfgmem
set_property PROGRAM.FILES [list $boot_bin] $cfgmem
set_property PROGRAM.PRM_FILE {} $cfgmem
set_property PROGRAM.ZYNQ_FSBL_FILE [list $fsbl_elf] $cfgmem
set_property PROGRAM.UNUSED_PIN_TERMINATION {pull-none} $cfgmem

puts "INFO: Programming internal QSPI memory with BOOT.bin..."
program_hw_cfgmem -hw_cfgmem $cfgmem

puts "======================================================================"
puts "  INTERNAL QSPI FLASH SUCCESSFULLY PROGRAMMED!"
puts "======================================================================"
close_hw_target
disconnect_hw_server
close_hw_manager
