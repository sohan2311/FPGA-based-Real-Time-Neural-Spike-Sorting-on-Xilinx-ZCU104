set script_dir [file dirname [file normalize [info script]]]
set proj_dir   [file normalize "$script_dir/.."]
set proj_name  "Neural_Spike_2"
set part_name  "xczu7ev-ffvc1156-2-e"
set board_part "xilinx.com:zcu104:part0:1.1"
set do_impl    [expr {[lsearch $argv impl] >= 0}]
set jobs       8

puts "======================================================================"
puts "  ZCU104 NEURAL SPIKE SORTING - HDMI TX + PYNQ BUILD"
puts "  Project dir : $proj_dir"
puts "  Vivado      : [version -short]"
puts "======================================================================"

cd $proj_dir

set cur_proj ""
catch {set cur_proj [get_property NAME [current_project -quiet]]}
if {$cur_proj eq $proj_name} {
    puts "INFO: Using already-open project ${proj_name}..."
} elseif {[file exists "${proj_dir}/${proj_name}.xpr"]} {
    puts "INFO: Opening existing project ${proj_name}.xpr..."
    open_project "${proj_dir}/${proj_name}.xpr"
} else {
    puts "INFO: Creating project ${proj_name}..."
    create_project $proj_name $proj_dir -part $part_name
}

set_property part $part_name [current_project]
set_property board_part $board_part [current_project]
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
    "$proj_dir/src/hdmi/tmds_encoder.v" \
    "$proj_dir/src/hdmi/hdmi_gth_tx.v" \
    "$proj_dir/src/axi/axi_dataset_ctrl.v" \
    "$proj_dir/src/axi/axi_fb_overlay.v" \
    "$proj_dir/src/top/neural_spike_top.v" \
    "$proj_dir/src/top/zcu104_hdmi_top.v" \
]
foreach f $src_files {
    if {[get_files -quiet $f] eq ""} { add_files -norecurse -fileset sources_1 $f }
}
set_property top zcu104_hdmi_top [current_fileset]
update_compile_order -fileset sources_1

puts "INFO: Adding constraint file..."
set xdc "$proj_dir/constrs/zcu104_neural_spike.xdc"
if {[get_files -quiet $xdc] eq ""} { add_files -norecurse -fileset constrs_1 $xdc }

puts "INFO: Adding simulation testbenches..."
set sim_files [list \
    "$proj_dir/sim/tb_spike_sort_pipeline.v" \
    "$proj_dir/sim/tb_dashboard_display.v" \
    "$proj_dir/sim/tb_neural_spike_top.v" \
]
foreach f $sim_files {
    if {[get_files -quiet $f] eq ""} { add_files -norecurse -fileset sim_1 $f }
}
set_property top tb_neural_spike_top [get_filesets sim_1]
update_compile_order -fileset sim_1

puts "INFO: Creating block design neural_spike_bd..."
if {[get_bd_designs -quiet neural_spike_bd] ne ""} {
    close_bd_design [get_bd_designs neural_spike_bd]
}
set old_bd [get_files -quiet neural_spike_bd.bd]
if {$old_bd ne ""} {
    remove_files -fileset sources_1 $old_bd
}
set old_wrap [get_files -quiet neural_spike_bd_wrapper.v]
if {$old_wrap ne ""} { remove_files -fileset sources_1 $old_wrap }
catch {file delete -force "${proj_dir}/${proj_name}.srcs/sources_1/bd/neural_spike_bd"}
catch {file delete -force "${proj_dir}/${proj_name}.gen/sources_1/bd/neural_spike_bd"}

puts "INFO: Creating gt_hdmi_tx GTH IP..."
set old_ip [get_files -quiet gt_hdmi_tx.xci]
if {$old_ip ne ""} {
    remove_files -fileset sources_1 $old_ip
}
catch {file delete -force "${proj_dir}/${proj_name}.srcs/sources_1/ip/gt_hdmi_tx"}
catch {file delete -force "${proj_dir}/${proj_name}.gen/sources_1/ip/gt_hdmi_tx"}
create_ip -name gtwizard_ultrascale -vendor xilinx.com -library ip -module_name gt_hdmi_tx
set_property -dict [list \
    CONFIG.CHANNEL_ENABLE {X0Y16 X0Y17 X0Y18} \
    CONFIG.GT_DIRECTION {BOTH} \
    CONFIG.TX_LINE_RATE {0.7425} \
    CONFIG.TX_PLL_TYPE {QPLL0} \
    CONFIG.TX_REFCLK_FREQUENCY {148.5} \
    CONFIG.TX_REFCLK_SOURCE {X0Y16 clk0 X0Y17 clk0 X0Y18 clk0} \
    CONFIG.TX_DATA_ENCODING {RAW} \
    CONFIG.TX_USER_DATA_WIDTH {20} \
    CONFIG.TX_INT_DATA_WIDTH {20} \
    CONFIG.TX_BUFFER_MODE {1} \
    CONFIG.TX_OUTCLK_SOURCE {TXOUTCLKPMA} \
    CONFIG.RX_LINE_RATE {0.7425} \
    CONFIG.RX_PLL_TYPE {QPLL0} \
    CONFIG.RX_REFCLK_FREQUENCY {148.5} \
    CONFIG.RX_REFCLK_SOURCE {X0Y16 clk0 X0Y17 clk0 X0Y18 clk0} \
    CONFIG.RX_DATA_DECODING {RAW} \
    CONFIG.RX_USER_DATA_WIDTH {20} \
    CONFIG.RX_INT_DATA_WIDTH {20} \
    CONFIG.RX_BUFFER_MODE {1} \
    CONFIG.RX_OUTCLK_SOURCE {RXOUTCLKPMA} \
    CONFIG.LOCATE_COMMON {CORE} \
    CONFIG.LOCATE_TX_USER_CLOCKING {CORE} \
    CONFIG.LOCATE_RX_USER_CLOCKING {CORE} \
    CONFIG.LOCATE_RESET_CONTROLLER {CORE} \
    CONFIG.FREERUN_FREQUENCY {25} \
] [get_ips gt_hdmi_tx]
generate_target all [get_ips gt_hdmi_tx]

create_bd_design "neural_spike_bd"

set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e zynq_ultra_ps_e_0]
apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e \
    -config {apply_board_preset "1"} $ps

set_property -dict [list \
    CONFIG.PSU__USE__VIDEO {0} \
    CONFIG.PSU__USE__M_AXI_GP0 {0} \
    CONFIG.PSU__USE__M_AXI_GP1 {0} \
    CONFIG.PSU__USE__M_AXI_GP2 {1} \
    CONFIG.PSU__USE__S_AXI_GP2 {1} \
    CONFIG.PSU__SAXIGP2__DATA_WIDTH {64} \
    CONFIG.PSU__FPGA_PL0_ENABLE {1} \
    CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {100} \
    CONFIG.PSU__FPGA_PL1_ENABLE {1} \
    CONFIG.PSU__CRL_APB__PL1_REF_CTRL__FREQMHZ {25} \
    CONFIG.PSU__NUM_FABRIC_RESETS {1} \
] $ps

set rst_ps [create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset rst_ps8_0_100M]
connect_bd_net [get_bd_pins $ps/pl_clk0]    [get_bd_pins $rst_ps/slowest_sync_clk]
connect_bd_net [get_bd_pins $ps/pl_resetn0] [get_bd_pins $rst_ps/ext_reset_in]
connect_bd_net [get_bd_pins $ps/pl_clk0]    [get_bd_pins $ps/maxihpm0_lpd_aclk]

set axi_ic [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect axi_periph]
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {3}] $axi_ic
connect_bd_net [get_bd_pins $ps/pl_clk0] [get_bd_pins $axi_ic/ACLK] \
    [get_bd_pins $axi_ic/S00_ACLK] [get_bd_pins $axi_ic/M00_ACLK] [get_bd_pins $axi_ic/M01_ACLK] [get_bd_pins $axi_ic/M02_ACLK]
connect_bd_net [get_bd_pins $rst_ps/peripheral_aresetn] [get_bd_pins $axi_ic/ARESETN] \
    [get_bd_pins $axi_ic/S00_ARESETN] [get_bd_pins $axi_ic/M00_ARESETN] [get_bd_pins $axi_ic/M01_ARESETN] [get_bd_pins $axi_ic/M02_ARESETN]
connect_bd_intf_net [get_bd_intf_pins $ps/M_AXI_HPM0_LPD] [get_bd_intf_pins $axi_ic/S00_AXI]

set p_axi_ds [create_bd_intf_port -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 M_AXI_DATASET]
set_property -dict [list \
    CONFIG.PROTOCOL {AXI4LITE} \
    CONFIG.ADDR_WIDTH {16} \
    CONFIG.DATA_WIDTH {32} \
    CONFIG.HAS_BURST {0} \
    CONFIG.HAS_LOCK {0} \
    CONFIG.HAS_CACHE {0} \
    CONFIG.HAS_QOS {0} \
    CONFIG.HAS_REGION {0} \
] $p_axi_ds
connect_bd_intf_net [get_bd_intf_pins $axi_ic/M02_AXI] $p_axi_ds

set p_axi_hp0 [create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 S_AXI_HP0]
set_property -dict [list \
    CONFIG.PROTOCOL {AXI4} \
    CONFIG.ADDR_WIDTH {40} \
    CONFIG.DATA_WIDTH {64} \
    CONFIG.ID_WIDTH {6} \
    CONFIG.MAX_BURST_LENGTH {16} \
    CONFIG.SUPPORTS_NARROW_BURST {0} \
    CONFIG.HAS_BURST {1} \
    CONFIG.HAS_LOCK {1} \
    CONFIG.HAS_CACHE {1} \
    CONFIG.HAS_QOS {1} \
    CONFIG.HAS_PROT {1} \
] $p_axi_hp0
connect_bd_intf_net $p_axi_hp0 [get_bd_intf_pins $ps/S_AXI_HP0_FPD]
connect_bd_net [get_bd_pins $ps/pl_clk0] [get_bd_pins $ps/saxihp0_fpd_aclk]

set fmch_iic [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_iic fmch_axi_iic]
connect_bd_net [get_bd_pins $ps/pl_clk0]                [get_bd_pins $fmch_iic/s_axi_aclk]
connect_bd_net [get_bd_pins $rst_ps/peripheral_aresetn] [get_bd_pins $fmch_iic/s_axi_aresetn]
connect_bd_intf_net [get_bd_intf_pins $axi_ic/M00_AXI] [get_bd_intf_pins $fmch_iic/S_AXI]
set p_iic [create_bd_intf_port -mode Master -vlnv xilinx.com:interface:iic_rtl:1.0 fmch_iic]
connect_bd_intf_net [get_bd_intf_pins $fmch_iic/IIC] $p_iic

set hdmi_gpio [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio hdmi_ctrl_gpio]
set_property -dict [list \
    CONFIG.C_IS_DUAL {1} \
    CONFIG.C_GPIO_WIDTH {4} \
    CONFIG.C_ALL_OUTPUTS {1} \
    CONFIG.C_DOUT_DEFAULT {0x00000000} \
    CONFIG.C_GPIO2_WIDTH {4} \
    CONFIG.C_ALL_INPUTS_2 {1} \
] $hdmi_gpio
connect_bd_net [get_bd_pins $ps/pl_clk0]                [get_bd_pins $hdmi_gpio/s_axi_aclk]
connect_bd_net [get_bd_pins $rst_ps/peripheral_aresetn] [get_bd_pins $hdmi_gpio/s_axi_aresetn]
connect_bd_intf_net [get_bd_intf_pins $axi_ic/M01_AXI] [get_bd_intf_pins $hdmi_gpio/S_AXI]

set p_ctrl [create_bd_port -dir O -from 3 -to 0 hdmi_ctrl_o]
set p_stat [create_bd_port -dir I -from 3 -to 0 hdmi_stat_i]
connect_bd_net [get_bd_pins $hdmi_gpio/gpio_io_o]  $p_ctrl
connect_bd_net [get_bd_pins $hdmi_gpio/gpio2_io_i] $p_stat

set p_clk0 [create_bd_port -dir O -type clk -freq_hz 100000000 pl_clk0]
set_property CONFIG.ASSOCIATED_BUSIF {M_AXI_DATASET:S_AXI_HP0} $p_clk0
set p_clk1 [create_bd_port -dir O -type clk pl_clk1]
set p_rstn [create_bd_port -dir O -type rst pl_resetn0]
set p_arstn [create_bd_port -dir O -type rst axi_aresetn]
connect_bd_net [get_bd_pins $ps/pl_clk0]    $p_clk0
connect_bd_net [get_bd_pins $ps/pl_clk1]    $p_clk1
connect_bd_net [get_bd_pins $ps/pl_resetn0] $p_rstn
connect_bd_net [get_bd_pins $rst_ps/peripheral_aresetn] $p_arstn

assign_bd_address
regenerate_bd_layout
validate_bd_design
save_bd_design

puts "INFO: Generating Block Design Wrapper..."
set bd_file [get_files neural_spike_bd.bd]
generate_target all $bd_file
set wrapper [make_wrapper -files $bd_file -top -force]
add_files -norecurse $wrapper
set_property top zcu104_hdmi_top [current_fileset]
update_compile_order -fileset sources_1

puts "INFO: Project and block design created successfully!"

if {$do_impl} {
    puts "INFO: Resetting and launching Synthesis..."
    catch {set_property AUTO_INCREMENTAL_CHECKPOINT 0 [get_runs synth_1]}
    reset_run synth_1
    launch_runs synth_1 -jobs $jobs
    wait_on_run synth_1
    if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} {
        error "Synthesis failed! Check ${proj_name}.runs/synth_1/runme.log"
    }
    puts "INFO: Synthesis COMPLETED."

    catch {set_property AUTO_INCREMENTAL_CHECKPOINT 0 [get_runs impl_1]}
    catch {reset_run impl_1}
    launch_runs impl_1 -to_step write_bitstream -jobs $jobs
    wait_on_run impl_1
    if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} {
        error "Implementation failed! Check ${proj_name}.runs/impl_1/runme.log"
    }
    puts "INFO: Implementation + Bitstream COMPLETED."

    open_run impl_1
    file mkdir "$proj_dir/reports"
    report_utilization    -file "$proj_dir/reports/impl_utilization.rpt"
    report_timing_summary -file "$proj_dir/reports/impl_timing.rpt"
    report_drc            -file "$proj_dir/reports/impl_drc.rpt"
    report_power          -file "$proj_dir/reports/impl_power.rpt"

    file mkdir "$proj_dir/output"
    file copy -force "$proj_dir/${proj_name}.runs/impl_1/zcu104_hdmi_top.bit" \
                     "$proj_dir/output/neural_spike_hdmi.bit"
    file copy -force "$proj_dir/${proj_name}.gen/sources_1/bd/neural_spike_bd/hw_handoff/neural_spike_bd.hwh" \
                     "$proj_dir/output/neural_spike_hdmi.hwh"
    write_hw_platform -fixed -include_bit -force "$proj_dir/output/neural_spike_hdmi.xsa"

    puts "INFO: PYNQ Bitstream + HWH + XSA written to $proj_dir/output"
}

puts "======================================================================"
puts "  BUILD SCRIPT COMPLETE!"
puts "======================================================================"
