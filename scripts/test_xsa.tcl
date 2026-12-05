set dcp "D:/523EC0001_Sohan/Final_Project/Neural_Spike_2/Neural_Spike_2.runs/impl_1/neural_spike_bd_wrapper_routed.dcp"
set xsa "D:/523EC0001_Sohan/Final_Project/Neural_Spike_2/output/neural_spike_dp.xsa"

puts "Opening checkpoint $dcp..."
open_checkpoint $dcp
puts "Writing HW platform to $xsa..."
write_hw_platform -fixed -include_bit -force $xsa
puts "SUCCESS! File size: [file size $xsa] bytes"
close_design
