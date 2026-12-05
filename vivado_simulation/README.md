# Complete Vivado Behavioral Simulation Suite (`vivado_simulation/`)

This directory contains the complete, self-contained **Vivado `xsim` behavioral simulation environment**, pre-compiled waveform database (`xsim_behav/tb_neural_spike_top_behav.wdb`), comment-free batch/PowerShell simulation runners, and verified raw execution logs across all active RTL testbenches.

---

## 1. Simulation Testbench Matrix (Verified in AMD Vivado `xsim` 2025.2)

| Testbench | DUT Scope | Clocks & Duration | Key Verified Results | Log File |
| :--- | :--- | :--- | :--- | :--- |
| **`tb_spike_sort_pipeline.v`** | `spike_sort_pipeline` (`spike_gen`, `bandpass_fir`, `neo_detector`, `waveform_buffer`, `feature_extract`, `online_cluster`) | `150 MHz` (`6.667 ns`), `45.000 ms` (`5,396` TDM samples) | **6 spikes detected** across all 4 channels (`CH0=2, CH1=1, CH2=2, CH3=1`), **6 features extracted**, **6 cluster assignments** (`C0=1, C1=1, C2=4`), exact `0.800 ms` (`800,400 ns`) detect-to-feature window wait | [`sim_tb_spike_sort_pipeline.log`](./logs/sim_tb_spike_sort_pipeline.log) |
| **`tb_axi_fb_overlay.v`** | `axi_dataset_ctrl` + `axi_fb_overlay` (AXI4-Lite slave + 64-bit AXI4 DDR4 read master + alpha compositor + cursor) | `100 MHz` AXI + `74.25 MHz` pixel (`18.116 ms`) | `VERSION_ID = 4e533202`, `CH0_SPIKES = 31`, `FB_STATUS = 0x0000054b` (`fb_act=1, frame_tog=1, underrun=0, dip=0101`), **`ALL TESTS PASSED`** | [`sim_tb_axi_fb_overlay.log`](./logs/sim_tb_axi_fb_overlay.log) |
| **`tb_neural_spike_top.v`** | `neural_spike_top` (`MMCME4_BASE`, `spike_sort_pipeline`, `hdmi_timing_gen`, `dashboard_renderer`, `ad2_*`) | `100 MHz` PS model $\to$ `148.5 MHz` proc + `74.25 MHz` pixel (`122.46 us`, 5 scanlines) | `dp_video_clk = 13.4680 ns` (**74.250 MHz exact**), `line_length = 1650`, `active_pixels = 1280`, `nonblack = 6395`, **`RESULT: PASS - 720p60 Live-Video timing & RGB graphics VERIFIED!`** | [`sim_tb_neural_spike_top.log`](./logs/sim_tb_neural_spike_top.log) |
| **`tb_dashboard_display.v`** | Legacy standalone `hdmi_transmitter` bench | `74.25 MHz` / `150 MHz` | Archived in [`sim/`](../sim/tb_dashboard_display.v); targets an earlier `hdmi_transmitter` port interface (`tmds_red/green/blue/clk_sym`) superseded by `hdmi_gth_tx.v` and `tb_neural_spike_top.v` | — |

---

## 2. Detailed Event Breakdown from `tb_spike_sort_pipeline.v`

From [`sim_tb_spike_sort_pipeline.log`](./logs/sim_tb_spike_sort_pipeline.log) (run on the comment-free RTL):
- **Phase 1 (Default Threshold = `3000`, `0.103 ms` – `22.500 ms`):**
  1. **Spike #1 (`CH0`)**: Waveform start `1.367 ms` $\to$ Detected `2.267 ms` (`peak=1710`) $\to$ Feature `3.068 ms` (`width=65131, area=1250`) $\to$ **`Cluster 1`** (`detect-to-cluster = 0.8004 ms`).
  2. **Spike #2 (`CH1`)**: Waveform start `2.201 ms` $\to$ Detected `3.101 ms` (`peak=1482`) $\to$ Feature `3.902 ms` (`width=1820, area=-731`) $\to$ **`Cluster 2`** (`detect-to-cluster = 0.8004 ms`).
  3. **Spike #3 (`CH2`)**: Waveform start `3.034 ms` $\to$ Detected `3.835 ms` (`peak=1620`) $\to$ Feature `4.636 ms` (`width=113, area=-974`) $\to$ **`Cluster 0`** (`detect-to-cluster = 0.8004 ms`).
  4. **Spike #4 (`CH3`)**: Waveform start `3.868 ms` $\to$ Detected `4.769 ms` (`peak=1688`) $\to$ Feature `5.570 ms` (`width=1756, area=-706`) $\to$ **`Cluster 2`** (`detect-to-cluster = 0.8004 ms`).
- **Phase 2 (Threshold Raised to `5000`, `22.500 ms` – `45.000 ms`):**
  5. **Spike #5 (`CH2`)**: Detected `35.042 ms` (`peak=1644`) $\to$ **`Cluster 2`**.
  6. **Spike #6 (`CH0`)**: Detected `43.242 ms` (`peak=177`) $\to$ **`Cluster 2`**.

---

## 3. How to Re-Run All Simulations

### Option A — Automated PowerShell / Batch Runner (Comment-Free RTL)
```powershell
powershell -ExecutionPolicy Bypass -File .\vivado_simulation\run_all_simulations.ps1
```
*(Or run `.\vivado_simulation\run_all_simulations.bat` from Command Prompt.)*

### Option B — Open Pre-Built Vivado GUI Simulation
1. Open [`Neural_Spike_2.xpr`](../Neural_Spike_2.xpr) in AMD Vivado.
2. In **Flow Navigator $\to$ SIMULATION $\to$ Run Simulation $\to$ Run Behavioral Simulation**, Vivado launches [`tb_neural_spike_top.v`](../sim/tb_neural_spike_top.v) using the configuration in [`xsim_behav/`](./xsim_behav).
3. Pre-captured waveform database: [`xsim_behav/tb_neural_spike_top_behav.wdb`](./xsim_behav/tb_neural_spike_top_behav.wdb).
