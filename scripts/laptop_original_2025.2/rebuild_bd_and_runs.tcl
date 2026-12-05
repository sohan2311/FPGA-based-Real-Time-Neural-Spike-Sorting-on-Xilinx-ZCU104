set proj_dir "D:/MTech_1st_Year/FPGA_Lab/Final_Project/Neural_Spike"
cd $proj_dir

puts "======================================================================"
puts "  REBUILDING BLOCK DESIGN AND RUNNING FULL SYNTHESIS & IMPLEMENTATION "
puts "======================================================================"

open_project "${proj_dir}/Neural_Spike.xpr"

puts "INFO: Removing old block design..."
catch {close_bd_design [get_bd_designs -quiet neural_spike_bd]}
set old_bd [get_files -quiet neural_spike_bd.bd]
if {$old_bd ne ""} {
    remove_files -fileset sources_1 $old_bd
}
catch {file delete -force "${proj_dir}/Neural_Spike.srcs/sources_1/bd/neural_spike_bd"}
catch {file delete -force "${proj_dir}/Neural_Spike.gen/sources_1/bd/neural_spike_bd"}

puts "INFO: Creating fresh neural_spike_bd..."
create_bd_design "neural_spike_bd"

puts "INFO: Instantiating Zynq UltraScale+ PS..."
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e zynq_ultra_ps_e_0]
apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e \
    -config {apply_board_preset "1"} $ps

set_property -dict [list \
    CONFIG.PSU__USE__VIDEO {1} \
    CONFIG.PSU__USE__M_AXI_GP0 {0} \
    CONFIG.PSU__USE__M_AXI_GP1 {0} \
    CONFIG.PSU__USE__M_AXI_GP2 {0} \
    CONFIG.PSU__FPGA_PL0_ENABLE {1} \
    CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {100} \
    CONFIG.PSU__NUM_FABRIC_RESETS {1} \
] $ps

puts "INFO: Instantiating neural_spike_top RTL module..."
set top [create_bd_cell -type module -reference neural_spike_top neural_spike_top_0]

connect_bd_net [get_bd_pins $ps/pl_clk0]    [get_bd_pins $top/pl_clk_100]
connect_bd_net [get_bd_pins $ps/pl_resetn0] [get_bd_pins $top/pl_resetn]

connect_bd_net [get_bd_pins $top/dp_video_clk] [get_bd_pins $ps/dp_video_in_clk]
connect_bd_net [get_bd_pins $top/dp_hsync]     [get_bd_pins $ps/dp_live_video_in_hsync]
connect_bd_net [get_bd_pins $top/dp_vsync]     [get_bd_pins $ps/dp_live_video_in_vsync]
connect_bd_net [get_bd_pins $top/dp_de]        [get_bd_pins $ps/dp_live_video_in_de]
connect_bd_net [get_bd_pins $top/dp_pixel]     [get_bd_pins $ps/dp_live_video_in_pixel1]

set zero36 [create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant gfx_zero]
set_property -dict [list CONFIG.CONST_WIDTH {36} CONFIG.CONST_VAL {0}] $zero36
connect_bd_net [get_bd_pins $zero36/dout] [get_bd_pins $ps/dp_live_gfx_pixel1_in]

set zero8 [create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant alpha_zero]
set_property -dict [list CONFIG.CONST_WIDTH {8} CONFIG.CONST_VAL {0}] $zero8
connect_bd_net [get_bd_pins $zero8/dout] [get_bd_pins $ps/dp_live_gfx_alpha_in]

foreach pin {btn dip_sw led ad2_spike_flag ad2_valid ad2_cluster_id ad2_event_cnt ad2_dac_pwm} {
    make_bd_pins_external [get_bd_pins $top/$pin]
}

regenerate_bd_layout
validate_bd_design
save_bd_design

puts "INFO: Generating Block Design Wrapper..."
set bd_file [get_files neural_spike_bd.bd]
generate_target all $bd_file
set wrapper [make_wrapper -files $bd_file -top -force]
add_files -norecurse $wrapper
set_property top neural_spike_bd_wrapper [current_fileset]
update_compile_order -fileset sources_1

puts "INFO: Block Design created and validated successfully!"

puts "INFO: Resetting and launching Synthesis (synth_1)..."
reset_run synth_1
launch_runs synth_1 -jobs 8
wait_on_run synth_1

if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} {
    error "Synthesis failed! Check synth_1 log."
}
puts "INFO: Synthesis COMPLETED successfully!"

puts "INFO: Launching Implementation and Bitstream Generation (impl_1)..."
reset_run impl_1
launch_runs impl_1 -to_step write_bitstream -jobs 8
wait_on_run impl_1

if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} {
    error "Implementation failed! Check impl_1 log."
}
puts "INFO: Implementation & Bitstream Generation COMPLETED successfully!"

file mkdir "${proj_dir}/output"
file copy -force "${proj_dir}/Neural_Spike.runs/impl_1/neural_spike_bd_wrapper.bit" "${proj_dir}/output/neural_spike_dp.bit"
puts "INFO: Bitstream saved to ${proj_dir}/output/neural_spike_dp.bit"

close_project
puts "======================================================================"
puts "  ALL TASKS COMPLETED SUCCESSFULLY!"
puts "======================================================================"
