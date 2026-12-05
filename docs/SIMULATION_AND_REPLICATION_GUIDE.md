# Complete Step-by-Step Guide: Vivado Simulation, Hardware Build, PYNQ Runtime & ZCU104 Replication

This manual provides end-to-end instructions to inspect, simulate, synthesize, implement, and run the **Real-Time Neural Spike Sorting & Dual-Monitor ZCU104 System** on **AMD Vivado 2023.2 / 2025.2**, **Vitis 2023.2**, and **PYNQ Linux**.

---

## 1. Repository Map

| Path | Contents |
| :--- | :--- |
| [`Neural_Spike_2.xpr`](../Neural_Spike_2.xpr) | Openable Vivado project integrating `neural_spike_bd`, custom PL cores, constraints, and `sim_1` |
| [`src/`](../src) | Comment-free Verilog RTL (`spike_sorting/`, `display/`, `hdmi/`, `axi/`, `top/`) |
| [`sim/`](../sim) | Comment-free behavioral testbenches (`tb_spike_sort_pipeline.v`, `tb_axi_fb_overlay.v`, `tb_neural_spike_top.v`, `tb_dashboard_display.v`) |
| [`vivado_simulation/`](../vivado_simulation) | Self-contained `xsim` simulation runner, `xsim_behav/` waveform database (`.wdb`), and verified execution logs |
| [`constrs/zcu104_neural_spike.xdc`](../constrs/zcu104_neural_spike.xdc) | ZCU104 pinout, LVDS/GTH, PMOD0 AD2 telemetry, and async CDC clock-group constraints |
| [`sw/neural_spike_os/`](../sw/neural_spike_os) | Comment-free ARM64 C Lite-OS GUI (`main.c`, `axi_regs.h`, `font8x16.h`, `Makefile`) |
| [`scripts/`](../scripts) | Comment-free Python PYNQ host (`pynq_run.py`), launcher (`start_os.sh`), Vivado Tcl, and Vitis build scripts |
| [`samples/`](../samples) | 11 standard 4-channel 30 kSps neural CSV datasets + [`README_DATASETS.md`](../samples/README_DATASETS.md) |
| [`output/`](../output) | Ready-to-deploy `neural_spike_hdmi.bit`, `.hwh`, `.xsa`, `BOOT.bin`, and ELFs |
| [`reports/`](../reports) | Post-implementation (`impl/`) and synthesis (`synth/`) timing, utilization, power, and DRC reports |

---

## 2. Running Behavioral Simulations (`xsim`)

### Option A: Automated Full Simulation Suite
```powershell
powershell -ExecutionPolicy Bypass -File .\vivado_simulation\run_all_simulations.ps1
```
Produces fresh logs in [`vivado_simulation/logs/`](../vivado_simulation/logs) for:
1. `tb_spike_sort_pipeline` (`45.0 ms` @ `150 MHz`, 6 spikes across 4 channels, 6 features, 6 cluster classifications)
2. `tb_axi_fb_overlay` (`18.1 ms`, AXI4-Lite register + 64-bit AXI4 DDR4 read master + hardware cursor)
3. `tb_neural_spike_top` (`122.5 us`, `MMCME4_BASE` `74.250 MHz` lock + CEA-861 `1650 x 750` / `1280 x 720` timing + non-black pixels)

### Option B: Vivado GUI Simulation
> **Windows Path-Length Tip:** If cloning into a deep Windows path, map a virtual drive letter before opening Vivado (`subst V: .` in the repository root, then open `V:\Neural_Spike_2.xpr`), or enable `git config --global core.longpaths true`.

1. Open [`Neural_Spike_2.xpr`](../Neural_Spike_2.xpr) in AMD Vivado.
2. Click **Flow Navigator $\to$ SIMULATION $\to$ Run Simulation $\to$ Run Behavioral Simulation**.
3. Run all (`run -all` or `F3`) to inspect `dp_video_clk`, `dp_hsync`, `dp_vsync`, `dp_de`, `dp_pixel`, and `ad2_*` telemetry signals.

---

## 3. Rebuilding Bitstream & Vitis Software

1. **Rebuild Vivado Bitstream (`.bit`, `.hwh`, `.xsa`):**
   ```powershell
   vivado -mode batch -source scripts\build_project.tcl -tclargs impl
   ```
2. **Cross-Compile Lite-OS ARM64 Binary on ZCU104:**
   ```bash
   cd ~/neural_spike_hdmi
   make -C sw clean all
   cp sw/neural_spike_os ./neural_spike_os
   ```
   *(Or via Vitis XSCT on Windows using `scripts/build_vitis_os.tcl`.)*

---

## 4. ZCU104 Hardware Bring-Up & Dual-Monitor Observation

1. Set **`SW6`** to MicroSD boot (`ON, OFF, OFF, OFF` = `0xE`).
2. Connect **HDMI TX (`J1 / P7`, top connector)** to a `1280x720@60Hz` monitor, **USB Mouse** to **`J96`**, and **Ethernet** to **`J10`**.
3. Optionally probe **PMOD0 (`J55`)** pins (`G8=ad2_spike_flag`, `H8=ad2_valid`, `G7/H7=ad2_cluster_id[1:0]`, `G6/H6/J6/J7=ad2_event_cnt[3:0]`, `J9=ad2_dac_pwm`) on a **Digilent Analog Discovery 2** running WaveForms.
4. SSH into the board and start Lite-OS:
   ```bash
   ssh xilinx@172.16.72.41
   cd ~/neural_spike_hdmi
   ./start_os.sh
   ```
5. Use the USB mouse on **`J96`** (or SSH keys `1..4`, `a`, `p`, `s`, `b`, `r`, `e`, `q`) to switch pages, adjust NEO sensitivity (`4x`–`24x`), load any of the 11 datasets, and run the automated multi-dataset benchmark suite.
