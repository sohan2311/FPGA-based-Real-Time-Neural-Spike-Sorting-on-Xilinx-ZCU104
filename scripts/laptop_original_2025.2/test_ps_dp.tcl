set proj_name "test_ps_dp"
set proj_dir "D:/MTech_1st_Year/FPGA_Lab/Final_Project/Neural_Spike/test_bd"
file mkdir $proj_dir
create_project -in_memory -part "xczu7ev-ffvc1156-2-e"
set_property board_part "xilinx.com:zcu104:part0:1.1" [current_project]

create_bd_design "test_bd"
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e zynq_ultra_ps_e_0]
apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e -config {apply_board_preset "1"} $ps

set_property -dict [list \
    CONFIG.PSU__USE__VIDEO {1} \
    CONFIG.PSU__USE__M_AXI_GP0 {0} \
    CONFIG.PSU__USE__M_AXI_GP1 {0} \
    CONFIG.PSU__USE__M_AXI_GP2 {0} \
    CONFIG.PSU__FPGA_PL0_ENABLE {1} \
    CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {100} \
    CONFIG.PSU__NUM_FABRIC_RESETS {1} \
] $ps

puts "=== PINS MATCHING *dp_* ==="
foreach p [get_bd_pins -of_objects $ps -filter {NAME =~ *dp_*}] {
    puts "  PIN: $p  DIR: [get_property DIR $p]"
}
puts "=== PINS MATCHING *video* ==="
foreach p [get_bd_pins -of_objects $ps -filter {NAME =~ *video*}] {
    puts "  PIN: $p  DIR: [get_property DIR $p]"
}
puts "=== PINS MATCHING *live* ==="
foreach p [get_bd_pins -of_objects $ps -filter {NAME =~ *live*}] {
    puts "  PIN: $p  DIR: [get_property DIR $p]"
}
puts "=== ALL PS PINS ==="
foreach p [get_bd_pins -of_objects $ps] {
    puts "  PIN: $p"
}
close_bd_design [get_bd_designs test_bd]
