set script_dir [file dirname [file normalize [info script]]]
set proj_dir   [file normalize "$script_dir/.."]
set proj_name  "Neural_Spike_2"
set jobs       8

cd $proj_dir
puts "======================================================================"
puts "  OPENING PROJECT: ${proj_dir}/${proj_name}.xpr"
puts "======================================================================"
open_project "${proj_dir}/${proj_name}.xpr"

set_param synth.elaboration.rodinMoreOptions {set rt::extractNetlistGenomes false}

set ps_run [get_runs -quiet neural_spike_bd_zynq_ultra_ps_e_0_0_synth_1]
if {$ps_run ne ""} {
    if {[get_property PROGRESS $ps_run] ne "100%"} {
        puts "INFO: Resetting and launching PS IP run..."
        reset_run $ps_run
        launch_runs $ps_run -jobs 4
        wait_on_run $ps_run
        if {[get_property PROGRESS $ps_run] ne "100%"} {
            error "PS IP synthesis failed! Check $ps_run log."
        }
    } else {
        puts "INFO: PS IP synthesis is already 100% complete."
    }
}

set top_run [get_runs -quiet neural_spike_bd_neural_spike_top_0_0_synth_1]
if {$top_run ne ""} {
    if {[get_property PROGRESS $top_run] ne "100%"} {
        puts "INFO: Resetting and launching Top RTL module IP synthesis..."
        reset_run $top_run
        launch_runs $top_run -jobs 4
        wait_on_run $top_run
        if {[get_property PROGRESS $top_run] ne "100%"} {
            error "Top RTL module IP synthesis failed! Check $top_run log."
        }
    } else {
        puts "INFO: Top RTL module synthesis is already 100% complete."
    }
    puts "INFO: Top RTL module synthesis completed."
}

puts "INFO: Resetting and launching top-level synthesis (synth_1)..."
reset_run synth_1
launch_runs synth_1 -jobs $jobs
wait_on_run synth_1

if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} {
    error "Top-level synthesis failed! Check ${proj_name}.runs/synth_1/runme.log"
}
puts "INFO: Synthesis COMPLETED successfully!"

puts "INFO: Resetting and launching Implementation & Bitstream (impl_1)..."
reset_run impl_1
launch_runs impl_1 -to_step write_bitstream -jobs $jobs
wait_on_run impl_1

if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} {
    error "Implementation failed! Check ${proj_name}.runs/impl_1/runme.log"
}
puts "INFO: Implementation + Bitstream COMPLETED successfully!"

puts "INFO: Opening implemented design to generate timing & utilization reports..."
open_run impl_1

file mkdir "$proj_dir/reports"
report_utilization    -file "$proj_dir/reports/impl_utilization.rpt"
report_timing_summary -file "$proj_dir/reports/impl_timing.rpt"
report_drc            -file "$proj_dir/reports/impl_drc.rpt"
report_power          -file "$proj_dir/reports/impl_power.rpt"
puts "INFO: Reports generated in $proj_dir/reports"

file mkdir "$proj_dir/output"
file copy -force "$proj_dir/${proj_name}.runs/impl_1/neural_spike_bd_wrapper.bit" \
                 "$proj_dir/output/neural_spike_dp.bit"
puts "INFO: Bitstream copied to $proj_dir/output/neural_spike_dp.bit"

puts "INFO: Exporting Hardware Platform (.xsa)..."
write_hw_platform -fixed -include_bit -force "$proj_dir/output/neural_spike_dp.xsa"
puts "INFO: XSA written to $proj_dir/output/neural_spike_dp.xsa"

puts "INFO: Generating 32MB QSPI flash bin..."
catch {
    write_cfgmem -format bin -size 32 -interface SPIx4 \
        -loadbit "up 0x00000000 $proj_dir/output/neural_spike_dp.bit" \
        -file "$proj_dir/output/neural_spike_dp_qspi32.bin" -force
}

close_project
puts "======================================================================"
puts "  FULL VIVADO HARDWARE BUILD COMPLETED SUCCESSFULLY!"
puts "======================================================================"
