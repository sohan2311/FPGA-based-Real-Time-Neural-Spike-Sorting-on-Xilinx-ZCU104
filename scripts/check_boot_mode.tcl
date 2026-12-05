connect
targets -set -nocase -filter {name =~ "*PSU*"}
set bm [mrd -value 0xFF5E0204]
puts "BOOT_MODE_REG = $bm"
set mode [expr {$bm & 0xF}]
puts "BOOT_MODE_CODE = $mode"
if {$mode == 0} {
    puts "BOOT MODE IS: JTAG (0x0) - CORRECT FOR FLASHING!"
} elseif {$mode == 2} {
    puts "BOOT MODE IS: QSPI32 (0x2)"
} elseif {$mode == 14} {
    puts "BOOT MODE IS: SD1-LS (0xE) - INCORRECT! MUST BE JTAG (0x0) FOR FLASHING"
} else {
    puts "BOOT MODE IS: $mode"
}
