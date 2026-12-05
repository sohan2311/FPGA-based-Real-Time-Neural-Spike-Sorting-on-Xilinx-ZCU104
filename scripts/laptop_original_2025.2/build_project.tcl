set script_dir [file dirname [file normalize [info script]]]
set proj_dir   [file normalize "$script_dir/.."]
set proj_name  "Neural_Spike"
set part_name  "xczu7ev-ffvc1156-2-e"
set board_part "xilinx.com:zcu104:part0:1.1"
set do_impl    [expr {[lsearch $argv impl] >= 0}]

puts "======================================================================"
puts "  ZCU104 NEURAL SPIKE SORTING - DISPLAYPORT LIVE-VIDEO BUILD"
puts "======================================================================"

cd $proj_dir

if {[file exists "${proj_dir}/${proj_name}.xpr"]} {
    puts "INFO: Opening existing project ${proj_name}.xpr..."
    open_project "${proj_dir}/${proj_name}.xpr"
} else {
    puts "INFO: Creating project ${proj_name}..."
    create_project $proj_name $proj_dir -part $part_name
}

set_property part $part_name [current_project]
catch {set_property board_part $board_part [current_project]}
set_property target_language Verilog [current_project]
set_property default_lib xil_defaultlib [current_project]

puts "INFO: Adding RTL sources..."
set src_files [list \
    "$proj_dir/src/spike_sorting/spike_gen.v" \
    "$proj_dir/src/spike_sorting/bandpass_fir.v" \
    "$proj_dir/src/spike_sorting/neo_detector.v" \
    "$proj_dir/src/spike_sorting/waveform_buffer.v" \
    "$proj_dir/src/spike_sorting/feature_extract.v" \
    "$proj_dir/src/spike_sorting/online_cluster.v" \
    "$proj_dir/src/spike_sorting/spike_sort_pipeline.v" \
    "$proj_dir/src/display/color_palette.v" \
    "$proj_dir/src/display/char_rom.v" \
    "$proj_dir/src/display/strip_chart.v" \
    "$proj_dir/src/display/scatter_plot.v" \
    "$proj_dir/src/display/bar_chart.v" \
    "$proj_dir/src/display/telemetry_hud.v" \
    "$proj_dir/src/display/dashboard_renderer.v" \
    "$proj_dir/src/hdmi/hdmi_timing_gen.v" \
    "$proj_dir/src/top/neural_spike_top.v" \
]
catch {add_files -norecurse -fileset sources_1 $src_files}
update_compile_order -fileset sources_1

puts "INFO: Adding constraint file..."
catch {add_files -norecurse -fileset constrs_1 "$proj_dir/constrs/zcu104_neural_spike.xdc"}

puts "INFO: Adding simulation testbenches..."
set sim_files [list \
    "$proj_dir/sim/tb_spike_sort_pipeline.v" \
    "$proj_dir/sim/tb_dashboard_display.v" \
    "$proj_dir/sim/tb_neural_spike_top.v" \
]
catch {add_files -norecurse -fileset sim_1 $sim_files}
set_property top tb_neural_spike_top [get_filesets sim_1]
update_compile_order -fileset sim_1

puts "INFO: Creating block design neural_spike_bd..."
catch {close_bd_design [get_bd_designs -quiet neural_spike_bd]}
set old_bd [get_files -quiet neural_spike_bd.bd]
if {$old_bd ne ""} {
    remove_files -fileset sources_1 $old_bd
    file delete -force "${proj_dir}/Neural_Spike.srcs/sources_1/bd/neural_spike_bd"
}

create_bd_design "neural_spike_bd"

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
set wrapper [make_wrapper -files $bd_file -top]
add_files -norecurse $wrapper
set_property top neural_spike_bd_wrapper [current_fileset]
update_compile_order -fileset sources_1

puts "INFO: Project and block design created successfully!"

if {$do_impl} {
    puts "INFO: Resetting and launching Synthesis & Implementation..."
    reset_run -quiet synth_1
    launch_runs synth_1 -jobs 8
    wait_on_run synth_1
    if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} {
        error "Synthesis failed! Check synth_1 log."
    }

    launch_runs impl_1 -to_step write_bitstream -jobs 8
    wait_on_run impl_1
    if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} {
        error "Implementation failed! Check impl_1 log."
    }

    open_run impl_1
    file mkdir "$proj_dir/reports"
    report_utilization    -file "$proj_dir/reports/impl_utilization.rpt"
    report_timing_summary -file "$proj_dir/reports/impl_timing.rpt"
    report_drc            -file "$proj_dir/reports/impl_drc.rpt"

    file mkdir "$proj_dir/output"
    write_hw_platform -fixed -include_bit -force "$proj_dir/output/neural_spike_dp.xsa"
    file copy -force "$proj_dir/${proj_name}.runs/impl_1/neural_spike_bd_wrapper.bit" \
                     "$proj_dir/output/neural_spike_dp.bit"
    puts "INFO: Bitstream + XSA written to $proj_dir/output"
}

puts "======================================================================"
puts "  BUILD SCRIPT COMPLETE!"
puts "======================================================================"
