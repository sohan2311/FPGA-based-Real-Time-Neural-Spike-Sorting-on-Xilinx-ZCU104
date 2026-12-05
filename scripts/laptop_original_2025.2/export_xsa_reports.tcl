set proj_dir "D:/MTech_1st_Year/FPGA_Lab/Final_Project/Neural_Spike"
cd $proj_dir

puts "======================================================================"
puts "  EXPORTING HARDWARE DEFINITION (XSA) AND REPORTS                     "
puts "======================================================================"

puts "INFO: Opening project..."
open_project "${proj_dir}/Neural_Spike.xpr"

puts "INFO: Writing hardware platform (XSA) with bitstream..."
file mkdir "${proj_dir}/output"
write_hw_platform -fixed -include_bit -force "${proj_dir}/output/neural_spike_dp.xsa"

puts "INFO: Opening routed checkpoint for reports..."
open_checkpoint "${proj_dir}/Neural_Spike.runs/impl_1/neural_spike_bd_wrapper_routed.dcp"

file mkdir "${proj_dir}/reports"
puts "INFO: Generating utilization report..."
report_utilization    -file "${proj_dir}/reports/impl_utilization.rpt"
puts "INFO: Generating timing summary report..."
report_timing_summary -file "${proj_dir}/reports/impl_timing.rpt"
puts "INFO: Generating DRC report..."
report_drc            -file "${proj_dir}/reports/impl_drc.rpt"

puts "======================================================================"
puts "  EXPORT SUCCESSFUL!"
puts "  1. Bitstream: ${proj_dir}/output/neural_spike_dp.bit"
puts "  2. XSA:       ${proj_dir}/output/neural_spike_dp.xsa"
puts "  3. Reports:   ${proj_dir}/reports/"
puts "======================================================================"
