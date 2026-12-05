set proj_dir "D:/MTech_1st_Year/FPGA_Lab/Final_Project/Neural_Spike"
cd $proj_dir

puts "======================================================================"
puts "  EXPORTING HARDWARE DEFINITION (XSA) WITH BITSTREAM                   "
puts "======================================================================"

open_project "${proj_dir}/Neural_Spike.xpr"

file mkdir "${proj_dir}/output"
write_hw_platform -fixed -include_bit -force "${proj_dir}/output/neural_spike_dp.xsa"

close_project
puts "======================================================================"
puts "  XSA EXPORTED SUCCESSFULLY: ${proj_dir}/output/neural_spike_dp.xsa   "
puts "======================================================================"
