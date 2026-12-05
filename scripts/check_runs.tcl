open_project Neural_Spike_2.xpr
puts "=== RUNS STATUS ==="
foreach r [get_runs] {
    puts "$r : [get_property STATUS [get_runs $r]] (progress: [get_property PROGRESS [get_runs $r]])"
}
close_project
