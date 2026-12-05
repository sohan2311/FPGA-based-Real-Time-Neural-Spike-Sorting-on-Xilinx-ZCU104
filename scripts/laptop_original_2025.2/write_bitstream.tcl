set proj_dir "D:/MTech_1st_Year/FPGA_Lab/Final_Project/Neural_Spike"
cd $proj_dir

puts "======================================================================"
puts "  GENERATING BITSTREAM, 32MB QSPI BIN, AND HARDWARE PLATFORM (XSA)   "
puts "======================================================================"

puts "INFO: Opening routed checkpoint..."
open_checkpoint "${proj_dir}/Neural_Spike.runs/impl_1/neural_spike_bd_wrapper_routed.dcp"

puts "INFO: Setting DRC & Bitstream Configuration properties..."
set_property SEVERITY {Warning} [get_drc_checks NSTD-1]
set_property SEVERITY {Warning} [get_drc_checks UCIO-1]
set_property BITSTREAM.Config.SPI_buswidth 4 [current_design]
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]

puts "INFO: Generating implementation reports..."
file mkdir "${proj_dir}/reports"
report_utilization    -file "${proj_dir}/reports/impl_utilization.rpt"
report_timing_summary -file "${proj_dir}/reports/impl_timing.rpt"
report_drc            -file "${proj_dir}/reports/impl_drc.rpt"

puts "INFO: Writing Bitstream..."
file mkdir "${proj_dir}/output"
write_bitstream -force "${proj_dir}/output/neural_spike_dp.bit"
file copy -force "${proj_dir}/output/neural_spike_dp.bit" "${proj_dir}/Neural_Spike.runs/impl_1/neural_spike_bd_wrapper.bit"

puts "INFO: Generating 32MB QSPI Flash Configuration Memory File (.bin)..."
write_cfgmem -format bin -size 32 -interface SPIx4 \
    -loadbit "up 0x00000000 ${proj_dir}/output/neural_spike_dp.bit" \
    -file "${proj_dir}/output/neural_spike_dp_qspi32.bin" -force

puts "INFO: Generating Hardware Definition Platform (.xsa)..."
close_design
open_project "${proj_dir}/Neural_Spike.xpr"
write_hw_platform -fixed -include_bit -force "${proj_dir}/output/neural_spike_dp.xsa"

puts "======================================================================"
puts "  ALL ARTIFACTS GENERATED SUCCESSFULLY!"
puts "  1. Bitstream:      ${proj_dir}/output/neural_spike_dp.bit"
puts "  2. QSPI Flash Bin: ${proj_dir}/output/neural_spike_dp_qspi32.bin"
puts "  3. Hardware XSA:   ${proj_dir}/output/neural_spike_dp.xsa"
puts "  4. Reports:        ${proj_dir}/reports/"
puts "======================================================================"
