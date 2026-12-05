set script_dir [file dirname [file normalize [info script]]]
set proj_dir   [file normalize "$script_dir/.."]
cd $proj_dir

puts "Writing 32MB QSPI bin..."
write_cfgmem -format bin -size 32 -interface SPIx4 \
    -loadbit "up 0x00000000 output/neural_spike_dp.bit" \
    -file "output/neural_spike_dp_qspi32.bin" -force
puts "SUCCESS: [file size output/neural_spike_dp_qspi32.bin] bytes"
