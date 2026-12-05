set proj_dir "D:/MTech_1st_Year/FPGA_Lab/Final_Project/Neural_Spike"
cd $proj_dir

puts "======================================================================"
puts "  GENERATING 32MB QSPI FLASH BINARY & HARDWARE PLATFORM (XSA)         "
puts "======================================================================"

puts "INFO: Generating 32MB QSPI Flash Configuration Memory File (.bin)..."
write_cfgmem -format bin -size 32 -interface SPIx4 \
    -loadbit "up 0x00000000 ${proj_dir}/output/neural_spike_dp.bit" \
    -file "${proj_dir}/output/neural_spike_dp_qspi32.bin" -force

puts "INFO: Generating Hardware Definition (.xsa)..."
open_project "${proj_dir}/Neural_Spike.xpr"
write_hw_platform -fixed -include_bit -force "${proj_dir}/output/neural_spike_dp.xsa"

puts "INFO: Generating implementation reports..."
open_run impl_1
file mkdir "${proj_dir}/reports"
report_utilization    -file "${proj_dir}/reports/impl_utilization.rpt"
report_timing_summary -file "${proj_dir}/reports/impl_timing.rpt"
report_drc            -file "${proj_dir}/reports/impl_drc.rpt"

puts "======================================================================"
puts "  EXPORT COMPLETE!"
puts "  1. Bitstream:      ${proj_dir}/output/neural_spike_dp.bit"
puts "  2. QSPI Flash Bin: ${proj_dir}/output/neural_spike_dp_qspi32.bin"
puts "  3. Hardware XSA:   ${proj_dir}/output/neural_spike_dp.xsa"
puts "  4. Reports:        ${proj_dir}/reports/"
puts "======================================================================"
