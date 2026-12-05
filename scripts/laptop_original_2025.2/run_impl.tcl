set proj_dir "D:/MTech_1st_Year/FPGA_Lab/Final_Project/Neural_Spike"
open_project "${proj_dir}/Neural_Spike.xpr"

puts "INFO: Resetting synth_1..."
reset_run -quiet synth_1

puts "INFO: Launching synthesis and implementation to write_bitstream (8 jobs)..."
launch_runs impl_1 -to_step write_bitstream -jobs 8
wait_on_run impl_1

set impl_status [get_property STATUS [get_runs impl_1]]
set impl_prog   [get_property PROGRESS [get_runs impl_1]]

puts "======================================================================"
puts "  IMPLEMENTATION FINISHED"
puts "  STATUS:   $impl_status"
puts "  PROGRESS: $impl_prog"
puts "======================================================================"

if {$impl_prog eq "100%"} {
    open_run impl_1
    file mkdir "${proj_dir}/reports"
    report_utilization    -file "${proj_dir}/reports/impl_utilization.rpt"
    report_timing_summary -file "${proj_dir}/reports/impl_timing.rpt"
    report_drc            -file "${proj_dir}/reports/impl_drc.rpt"

    file mkdir "${proj_dir}/output"
    write_hw_platform -fixed -include_bit -force "${proj_dir}/output/neural_spike_dp.xsa"
    file copy -force "${proj_dir}/Neural_Spike.runs/impl_1/neural_spike_bd_wrapper.bit" \
                     "${proj_dir}/output/neural_spike_dp.bit"
    puts "INFO: Bitstream & XSA exported to ${proj_dir}/output/"
} else {
    puts "ERROR: Implementation did not reach 100%! Check runme.log in Neural_Spike.runs/impl_1"
}
