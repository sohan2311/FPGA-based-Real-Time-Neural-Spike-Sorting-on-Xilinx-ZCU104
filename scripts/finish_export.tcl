set script_dir [file dirname [file normalize [info script]]]
set proj_dir   [file normalize "$script_dir/.."]
set proj_name  "Neural_Spike_2"

cd $proj_dir
puts "======================================================================"
puts "  FINALIZING EXPORT FOR ${proj_name}"
puts "======================================================================"

file mkdir "$proj_dir/output"
file mkdir "$proj_dir/reports"

set bit_src "$proj_dir/${proj_name}.runs/impl_1/neural_spike_bd_wrapper.bit"
set bit_dst "$proj_dir/output/neural_spike_dp.bit"
if {[file exists $bit_src]} {
    file copy -force $bit_src $bit_dst
    puts "INFO: Bitstream copied to $bit_dst ([file size $bit_dst] bytes)"
} else {
    error "Bitstream not found at $bit_src!"
}

catch { file copy -force "$proj_dir/${proj_name}.runs/impl_1/neural_spike_bd_wrapper_timing_summary_routed.rpt" "$proj_dir/reports/impl_timing.rpt" }
catch { file copy -force "$proj_dir/${proj_name}.runs/impl_1/neural_spike_bd_wrapper_utilization_placed.rpt"   "$proj_dir/reports/impl_utilization.rpt" }
catch { file copy -force "$proj_dir/${proj_name}.runs/impl_1/neural_spike_bd_wrapper_drc_routed.rpt"          "$proj_dir/reports/impl_drc.rpt" }
catch { file copy -force "$proj_dir/${proj_name}.runs/impl_1/neural_spike_bd_wrapper_power_routed.rpt"        "$proj_dir/reports/impl_power.rpt" }
puts "INFO: Implementation reports copied to $proj_dir/reports"

puts "INFO: Opening project to export hardware platform (.xsa)..."
open_project "${proj_dir}/${proj_name}.xpr"

set xsa_dst "$proj_dir/output/neural_spike_dp.xsa"
write_hw_platform -fixed -include_bit -force $xsa_dst
puts "INFO: Hardware platform exported to $xsa_dst ([file size $xsa_dst] bytes)"

puts "INFO: Generating 32MB QSPI Flash Configuration Memory File (.bin)..."
set qspi_bin "$proj_dir/output/neural_spike_dp_qspi32.bin"
catch {
    write_cfgmem -format bin -size 32 -interface SPIx4 \
        -loadbit "up 0x00000000 $bit_dst" \
        -file $qspi_bin -force
    puts "INFO: QSPI flash bin written to $qspi_bin ([file size $qspi_bin] bytes)"
}

close_project
puts "======================================================================"
puts "  HARDWARE EXPORT COMPLETE!"
puts "======================================================================"
