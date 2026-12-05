set proj_dir "D:/MTech_1st_Year/FPGA_Lab/Final_Project/Neural_Spike"
cd $proj_dir
open_project "${proj_dir}/Neural_Spike.xpr"

puts "INFO: Resetting impl_1 and synth_1..."
reset_run -quiet impl_1
reset_run -quiet synth_1

puts "======================================================================"
puts "  STEP 1: RUNNING TOP-LEVEL SYNTHESIS (synth_1)                      "
puts "======================================================================"
launch_runs synth_1 -jobs 8
wait_on_run synth_1

set s_status [get_property STATUS [get_runs synth_1]]
set s_prog   [get_property PROGRESS [get_runs synth_1]]
puts "INFO: synth_1 status: $s_status ($s_prog)"

if {$s_prog ne "100%"} {
    puts "ERROR: synth_1 failed! Check Neural_Spike.runs/synth_1/runme.log"
    exit 1
}

puts "======================================================================"
puts "  STEP 2: RUNNING IMPLEMENTATION & BITSTREAM (impl_1)                "
puts "======================================================================"
launch_runs impl_1 -to_step write_bitstream -jobs 8
wait_on_run impl_1

set i_status [get_property STATUS [get_runs impl_1]]
set i_prog   [get_property PROGRESS [get_runs impl_1]]
puts "INFO: impl_1 status: $i_status ($i_prog)"

if {$i_prog eq "100%"} {
    puts "SUCCESS: Implementation & bitstream completed successfully!"
    open_run impl_1
    file mkdir "${proj_dir}/reports"
    report_utilization    -file "${proj_dir}/reports/impl_utilization.rpt"
    report_timing_summary -file "${proj_dir}/reports/impl_timing.rpt"
    report_drc            -file "${proj_dir}/reports/impl_drc.rpt"

    file mkdir "${proj_dir}/output"
    write_hw_platform -fixed -include_bit -force "${proj_dir}/output/neural_spike_dp.xsa"
    file copy -force "${proj_dir}/Neural_Spike.runs/impl_1/neural_spike_bd_wrapper.bit" \
                     "${proj_dir}/output/neural_spike_dp.bit"
    puts "INFO: Exported output/neural_spike_dp.xsa and output/neural_spike_dp.bit"
} else {
    puts "ERROR: impl_1 failed! Check Neural_Spike.runs/impl_1/runme.log"
}
puts "======================================================================"
puts "  BUILD PROCESS COMPLETED                                            "
puts "======================================================================"
