set script_dir [file dirname [file normalize [info script]]]
set proj_dir   [file dirname $script_dir]
set xsa_path   [file join $proj_dir "output" "neural_spike_hdmi.xsa"]
set sw_dir     [file join $proj_dir "sw" "neural_spike_os"]
set ws_dir     [file join $proj_dir "vitis_ws"]

if {![file exists $xsa_path]} {
    error "XSA not found at $xsa_path — run Vivado build first (scripts/build_project.tcl impl)."
}

puts "======================================================================"
puts " Vitis 2023.2 XSCT — Building NeuralSpike Lite-OS (ARM64 Linux)"
puts " XSA       : $xsa_path"
puts " Sources   : $sw_dir"
puts " Workspace : $ws_dir"
puts "======================================================================"

if {[file exists $ws_dir]} {
    file delete -force $ws_dir
}
file mkdir $ws_dir

setws $ws_dir

platform create -name neural_spike_zcu104 \
    -hw $xsa_path \
    -os linux \
    -proc psu_cortexa53 \
    -arch 64-bit

platform generate

set dom_name [domain active]
puts "Active Linux domain: $dom_name"

app create -name neural_spike_os \
    -platform neural_spike_zcu104 \
    -domain $dom_name \
    -template {Linux Empty Application}

importsources -name neural_spike_os -path $sw_dir
app config -name neural_spike_os -add libraries m
app config -name neural_spike_os -set compiler-misc {-c -fmessage-length=0 -O2 -Wall -std=gnu11}

app build -name neural_spike_os

puts "======================================================================"
puts " Vitis Build Complete!"
puts " ELF Output : $ws_dir/neural_spike_os/Debug/neural_spike_os.elf"
puts "======================================================================"
