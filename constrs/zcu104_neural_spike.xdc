set_property PACKAGE_PIN D5 [get_ports {led[0]}]
set_property PACKAGE_PIN D6 [get_ports {led[1]}]
set_property PACKAGE_PIN A5 [get_ports {led[2]}]
set_property PACKAGE_PIN B5 [get_ports {led[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[*]}]

set_property PACKAGE_PIN B4 [get_ports {btn[0]}]
set_property PACKAGE_PIN C4 [get_ports {btn[1]}]
set_property PACKAGE_PIN B3 [get_ports {btn[2]}]
set_property PACKAGE_PIN C3 [get_ports {btn[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {btn[*]}]

set_property PACKAGE_PIN E4 [get_ports {dip_sw[0]}]
set_property PACKAGE_PIN D4 [get_ports {dip_sw[1]}]
set_property PACKAGE_PIN F5 [get_ports {dip_sw[2]}]
set_property PACKAGE_PIN F4 [get_ports {dip_sw[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {dip_sw[*]}]

set_property PACKAGE_PIN G8  [get_ports ad2_spike_flag]
set_property PACKAGE_PIN H8  [get_ports ad2_valid]
set_property PACKAGE_PIN G7  [get_ports {ad2_cluster_id[0]}]
set_property PACKAGE_PIN H7  [get_ports {ad2_cluster_id[1]}]
set_property PACKAGE_PIN G6  [get_ports {ad2_event_cnt[0]}]
set_property PACKAGE_PIN H6  [get_ports {ad2_event_cnt[1]}]
set_property PACKAGE_PIN J6  [get_ports {ad2_event_cnt[2]}]
set_property PACKAGE_PIN J7  [get_ports {ad2_event_cnt[3]}]
set_property PACKAGE_PIN J9  [get_ports ad2_dac_pwm]

set_property IOSTANDARD LVCMOS33 [get_ports ad2_*]
set_property DRIVE 8             [get_ports ad2_*]
set_property SLEW SLOW           [get_ports ad2_*]

set_property PACKAGE_PIN T8  [get_ports TX_REFCLK_P_IN]
create_clock -name tx_refclk_148m5 -period 6.734 [get_ports TX_REFCLK_P_IN]

set_property PACKAGE_PIN G21 [get_ports HDMI_TX_CLK_P_OUT]
set_property IOSTANDARD LVDS [get_ports HDMI_TX_CLK_P_OUT]

set_property PACKAGE_PIN E3  [get_ports TX_HPD_IN]
set_property IOSTANDARD LVCMOS33 [get_ports TX_HPD_IN]

set_property PACKAGE_PIN A2  [get_ports TX_EN_OUT]
set_property IOSTANDARD LVCMOS33 [get_ports TX_EN_OUT]

set_property PACKAGE_PIN M12 [get_ports IDT_8T49N241_RST_OUT]
set_property IOSTANDARD LVCMOS33 [get_ports IDT_8T49N241_RST_OUT]

set_property PACKAGE_PIN N11 [get_ports IDT_8T49N241_LOL_IN]
set_property IOSTANDARD LVCMOS33 [get_ports IDT_8T49N241_LOL_IN]

set_property PACKAGE_PIN D1  [get_ports fmch_iic_scl_io]
set_property IOSTANDARD LVCMOS33 [get_ports fmch_iic_scl_io]
set_property PACKAGE_PIN E1  [get_ports fmch_iic_sda_io]
set_property IOSTANDARD LVCMOS33 [get_ports fmch_iic_sda_io]

set_clock_groups -asynchronous \
    -group [get_clocks -of_objects [get_pins -hierarchical -filter {NAME =~ *zynq_ultra_ps_e_0/pl_clk0}]] \
    -group [get_clocks -include_generated_clocks -of_objects [get_pins u_neural_spike_top/u_mmcm/CLKOUT0]] \
    -group [get_clocks -include_generated_clocks -of_objects [get_pins -hierarchical -filter {NAME =~ *zynq_ultra_ps_e_0/pl_clk1}]] \
    -group [get_clocks -include_generated_clocks tx_refclk_148m5]

set_false_path -from [get_ports {btn[*]}]
set_false_path -from [get_ports {dip_sw[*]}]
set_false_path -from [get_ports {TX_HPD_IN IDT_8T49N241_LOL_IN}]
set_false_path -to   [get_ports {led[*]}]
set_false_path -to   [get_ports ad2_*]
set_false_path -to   [get_ports {TX_EN_OUT IDT_8T49N241_RST_OUT}]

set_property SEVERITY {Warning} [get_drc_checks NSTD-1]
set_property SEVERITY {Warning} [get_drc_checks UCIO-1]
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]
