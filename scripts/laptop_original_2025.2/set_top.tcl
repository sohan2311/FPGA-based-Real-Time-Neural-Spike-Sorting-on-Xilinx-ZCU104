set proj_dir "D:/MTech_1st_Year/FPGA_Lab/Final_Project/Neural_Spike"
cd $proj_dir
open_project "${proj_dir}/Neural_Spike.xpr"
set_property source_mgmt_mode All [current_project]
set_property top neural_spike_bd_wrapper [current_fileset]
update_compile_order -fileset sources_1
close_project
puts "Top module set to neural_spike_bd_wrapper successfully."
