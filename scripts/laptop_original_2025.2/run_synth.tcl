set proj_dir "D:/MTech_1st_Year/FPGA_Lab/Final_Project/Neural_Spike"
set proj_name "Neural_Spike"

cd $proj_dir
open_project "${proj_dir}/${proj_name}.xpr"

puts "======================================================================"
puts "  RUNNING SYNTHESIS FOR NEURAL SPIKE SORTING SYSTEM                   "
puts "======================================================================"

reset_run synth_1

launch_runs synth_1 -jobs 8
wait_on_run synth_1

open_run synth_1 -name synth_1

file mkdir "${proj_dir}/reports"

report_utilization -file "${proj_dir}/reports/synth_utilization.rpt" -pb "${proj_dir}/reports/synth_utilization.pb"
report_timing_summary -file "${proj_dir}/reports/synth_timing.rpt"

puts "======================================================================"
puts "  SYNTHESIS COMPLETED SUCCESSFULLY! REPORTS SAVED IN reports/         "
puts "======================================================================"
