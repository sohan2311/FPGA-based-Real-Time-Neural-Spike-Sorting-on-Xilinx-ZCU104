# How to Build, Launch & Control NeuralSpike Lite-OS on ZCU104

This project runs **NeuralSpike Lite-OS** on the **AMD/Xilinx ZCU104** FPGA board over **direct PL HDMI TX (`J1` / `P7`, 1280×720 @ 60 Hz)** with a **live 4-page interactive GUI**, **hardware USB mouse cursor on port `J96`**, **11 standard neural spike datasets**, and **automatic result export** to the PYNQ SD card for SSH retrieval.

---

## 1. Hardware Connections (ZCU104 Board)

1. **Boot Mode (`SW6` DIP Switch):** Set to MicroSD boot (`0xE`: SW6[1]=ON, SW6[2..4]=OFF).
2. **HDMI Monitor (`J1` / `P7` — HDMI TX):** Connect a 1280×720 (or 1080p auto-scaled) monitor to the ZCU104 **HDMI TX (`P7`, top stacked HDMI connector)**. *Note: `J16`/`P8` (bottom connector) is HDMI RX — use TX only.*
3. **USB Mouse (`J96` — PS USB 3.0 / 2.0 Type-A Hub):** Plug any standard wired or wireless USB mouse (including Logitech Unifying receivers) directly into **ZCU104 USB port `J96`**.
4. **Campus/Lab Ethernet (`J10` — PS GbE RJ45):** Connect Ethernet cable to `J10` for SSH access (`172.16.72.41` or board-assigned IP) and `scp` result downloads.
5. **UART Console (`J164` — micro-USB, optional):** 115200 baud 8N1 for checking boot IP (`ip -4 addr show eth0`) if needed.
6. **DIP Switches (`GPIO_DIP_SW0..3`):** Optional hardware overrides; **software UI toggles and buttons inside Lite-OS control pause, sensitivity, threshold, and dataset source directly from your mouse or SSH keyboard.**

---

## 2. Quick-Start via SSH (Recommended Workflow)

From your lab PC (Windows PowerShell / Terminal):

```powershell
ssh xilinx@172.16.72.41
```
*(Default password on PYNQ image: `xilinx`)*

Once logged in:

```bash
cd ~/neural_spike_hdmi
./start_os.sh
```

What `./start_os.sh` does automatically:
- Elevates via `sudo` while preserving the PYNQ virtual environment (`/etc/profile.d/pynq_venv.sh`) and Xilinx XRT environment (`/etc/profile.d/xrt_setup.sh`).
- Loads the FPGA bitstream `neural_spike_hdmi.bit` (`VERSION_ID = 0x4E533202`), configures IDT 8T49N241 & HDMI TX PHY, and allocates a non-cacheable `1280x720` ARGB1555 CMA framebuffer in DDR4 (`S_AXI_HP0_FPD`).
- Compiles `sw/neural_spike_os` automatically if needed and starts the Lite-OS GUI on HDMI TX + enables the **J96 USB mouse hardware cursor**.

To download saved sorting results back to your PC via `scp`:

```powershell
scp -r xilinx@172.16.72.41:~/neural_spike_hdmi/results ./zcu104_results
```

---

## 3. Controlling the 4-Page Lite-OS GUI (J96 USB Mouse + SSH Keys)

### USB Mouse (`J96`) Support
The Lite-OS binary (`sw/neural_spike_os/main.c`) uses **Linux `evdev` (`<linux/input.h>`)** with automatic hotplug probing (scanning `/dev/input/by-id/*-event-mouse`, `/dev/input/by-path/*-event-mouse`, and `/dev/input/event0..event15` for `EV_REL` + `REL_X`/`REL_Y`, with `/dev/input/mice` fallback). Move the mouse connected to **`J96`** to move the hardware cursor in real time and **Left-Click** any top navigation tab, button, toggle, or dataset card.

### Top Bar Tabs (Clickable or Keys `1`–`4`)
| Page | Tab / Key | Purpose |
| :--- | :--- | :--- |
| **Page 1** | **`1:LIVE` (`1`)** | Live 4-channel oscilloscope traces + 2D PCA cluster scatter plot + Cluster Firing-Rate histograms + **Brain Signal Detected** clinical telemetry strip + interactive hardware toggles (`PAUSE/RUN`, `SENS 4x..24x`, `SRC: EXT/BUILTIN`, `RESET COUNTS`, `EXPORT RESULT`). |
| **Page 2** | **`2:RESULTS` (`2`)** | Full text breakdown of **Sorted Clusters (`U1 FS-GABA`, `U2 RS-Glutamate`, `U3 IB-Burster`)**, **Per-Channel Spike Counts (`CH0`–`CH3`)**, **Cortical State & E/I Ratio**, and browser listing saved SD-card result files (`~/neural_spike_hdmi/results/`). |
| **Page 3** | **`3:DATASETS` (`3`)** | Interactive dataset browser for **all datasets in `~/neural_spike_hdmi/datasets/`** plus `[BUILTIN FPGA GENERATOR]`. Click any dataset card to stream it into hardware BRAM (`0x4000`–`0x7FFF`) and auto-export sorting results. |
| **Page 4** | **`4:BENCHMARK` (`4` or `a`)** | Automated multi-dataset **Benchmark Suite**: runs the hardware spike sorter across `[BUILTIN]` and all CSV datasets (`4096` frames each), computes firing rates, dominant unit, and brain state, displays a side-by-side comparison table, and writes `benchmark_suite_summary.csv` & `benchmark_suite_report.txt`. |

**Keyboard Shortcuts (SSH Terminal):** `[1..4]` Switch Page | `[a]` Run Full Benchmark Suite | `[p]` Pause/Resume | `[s]` Cycle Sensitivity | `[b]` Toggle Builtin/BRAM Source | `[r]` Reset Counters | `[e]` Export Snapshot | `[q]` Clean Exit.

---

## 4. Standard Test Datasets (`~/neural_spike_hdmi/datasets/`)

11 neural datasets (`4 channels × 4096 samples @ 30 kSps`, ~136.5 ms each) are installed and ready on the SD card:

1. `neural_4ch_demo.csv` (4,000 frames / 133.3 ms) — Baseline 4-channel multi-unit demo (`U1` FS-GABA dominant + `U2`/`U3` bursts)
2. `01_quiroga_easy1_snr20.csv` (4,096 frames / 136.5 ms) — Quiroga Wave_clus Easy1 (`SNR~20`) balanced tri-cluster benchmark
3. `02_quiroga_easy2_snr12.csv` (4,096 frames / 136.5 ms) — Quiroga Easy2 (`SNR~12`) elevated noise floor, Fast-Spiking `U1` dominant
4. `03_quiroga_difficult1_low_snr.csv` (4,096 frames / 136.5 ms) — Quiroga Difficult1 low-SNR noise stress test (`SENS 4x..16x`)
5. `04_quiroga_difficult2_burst_drift.csv` (4,096 frames / 136.5 ms) — Quiroga Difficult2 intrinsic `U3` burst amplitude decay + `U1`
6. `05_tetrode_4ch_localized.csv` (4,096 frames / 136.5 ms) — 4-channel tetrode triangulation cycling `CH0`–`CH3`
7. `06_cortical_layer5_pyramidal.csv` (4,096 frames / 136.5 ms) — Motor Cortex Layer 5 `U2` Regular-Spiking Pyramidal dominance
8. `07_hippocampal_ca1_sharp_burst.csv` (4,096 frames / 136.5 ms) — Hippocampal CA1 4-spike `U3` Intrinsic-Bursting complexes
9. `08_interneuron_fast_gamma_40hz.csv` (4,096 frames / 136.5 ms) — PV+ `U1` Fast-Spiking Interneuron ~40–60 Hz gamma rhythm
10. `09_epileptiform_hyper_sync.csv` (4,096 frames / 136.5 ms) — Pathological synchronous hyper-excitable multi-unit discharges
11. `10_resting_baseline_quiet.csv` (4,096 frames / 136.5 ms) — Quiet resting subthreshold cortex (`3` events/loop control)

Result files saved automatically to `~/neural_spike_hdmi/results/`:
- `latest_results.txt` & `latest_results.csv` (updated every 10s and on dataset/page actions)
- `sort_<dataset>_<timestamp>.txt` & `.csv` (archived per run)
- `benchmark_suite_report.txt` & `benchmark_suite_summary.csv` (from Page 4 `[4:BENCHMARK]`)

---

## 5. Vitis 2023.2 & Vivado 2023.2 Reproducibility (Windows Host)

- **Vivado 2023.2 Hardware Build & Sim:**
  - Framebuffer overlay testbench: `sim/tb_axi_fb_overlay.v` (`xsim` -> `VERSION_ID = 4e533202`, `FB_STATUS = 0x0000054b`, `ALL TESTS PASSED`)
  - Full SoC + HDMI testbench: `sim/tb_neural_spike_top.v` (`xsim` -> `RESULT: PASS - 720p60 Live-Video timing & RGB graphics VERIFIED!`)
  - Post-implementation ZCU104 reports (`reports/`): **WNS = `+1.097 ns`**, **WHS = `+0.009 ns`**, **WPWS = `+0.543 ns`** (`0` failing endpoints), **`21,125` CLB LUTs (`9.17%`)**, **`31,576` CLB Registers (`6.85%`)**, **`18` BRAM (`5.77%`)**, **`11` DSP48 (`0.64%`)**, Total On-Chip Power **`3.968 W`** (`28.9 C`).
- **Vitis 2023.2 Software Build & Normal Unified IDE GUI:**
  ```powershell
  D:\Vitis\2023.2\bin\xsct.bat scripts\build_vitis_os.tcl
  ```
  Produces the cross-compiled ARM64 ELF `vitis_ws/neural_spike_os/Debug/neural_spike_os.elf` from `output/neural_spike_hdmi.xsa` and `sw/neural_spike_os/main.c`.
  - **Open in Normal Vitis 2023.2 (Unified IDE):** On first open, click **`Migrate classic IDE workspace`** (`vitis_ws` → `vitis_unified_ws`). Thereafter, open `vitis_unified_ws` directly via **`File` → `Open Workspace...`** (or `D:\Vitis\2023.2\bin\vitis.bat -w D:\523EC0001_Sohan\Final_Project\Neural_Spike_2\vitis_unified_ws`).
  - Full command cheat sheet: see `COMMANDS_AND_QUICK_GUIDE.md`.

---

## 6. Professor Verification Checklist

1. Connect **HDMI TX (`J1/P7`)** to Monitor and **USB Mouse** to **`J96`**, then run `./start_os.sh` via SSH.
2. Verify **Page 1 (`1:LIVE`)** shows real-time 60 fps FPGA waveforms, 2D PCA cluster points, firing-rate bars, **Brain Signal Detected** telemetry, and `MOUSE:OK` when moving the **`J96`** mouse.
3. Click **`PAUSE`** and **`SENS 4x..24x`** with the **`J96`** mouse to demonstrate real-time PS→PL AXI control.
4. Click **`3:DATASETS`**, pick `09_epileptiform_hyper_sync.csv` vs `10_resting_baseline_quiet.csv`, then click **`2:RESULTS`** to show sorted clusters & detected brain state differences.
5. Click **`4:BENCHMARK`** → **`RUN ALL DATASETS`** to run all benchmarks automatically, then show `ls -lh ~/neural_spike_hdmi/results/` and `cat ~/neural_spike_hdmi/results/benchmark_suite_report.txt` in SSH.
