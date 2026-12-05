set script_dir [file dirname [file normalize [info script]]]
set out [file normalize "$script_dir/../output"]

foreach f {pmufw.elf fsbl.elf neural_spike_dp.bit dp_live_app.elf} {
    if {![file exists "$out/$f"]} { error "Missing $out/$f - run the builds first" }
}

connect
puts "Targets:"; targets

targets -set -nocase -filter {name =~ "*PSU*"}
mwr 0xffca0038 0x1ff
after 500

puts "INFO: Downloading PMU firmware..."
targets -set -nocase -filter {name =~ "*MicroBlaze PMU*"}
catch {stop}
dow "$out/pmufw.elf"
con
after 500

puts "INFO: Running FSBL on A53 #0 (PS init)..."
targets -set -nocase -filter {name =~ "*A53*#0"}
rst -processor -clear-registers
dow "$out/fsbl.elf"
con
after 5000
stop

puts "INFO: Programming PL bitstream..."
targets -set -nocase -filter {name =~ "*PSU*"}
fpga "$out/neural_spike_dp.bit"
after 1000

puts "INFO: Downloading and starting dp_live_app.elf..."
targets -set -nocase -filter {name =~ "*A53*#0"}
dow "$out/dp_live_app.elf"
con

puts "======================================================================"
puts "  DONE - dashboard should appear on the DisplayPort monitor."
puts "  UART (115200 8N1) on the 1st/2nd COM port of J164 shows app log."
puts "======================================================================"
