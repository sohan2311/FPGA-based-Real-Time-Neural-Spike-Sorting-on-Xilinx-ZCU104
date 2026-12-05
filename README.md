# FPGA-Based Real-Time Neural Spike Sorting & Micro-Electrode-Array Decoding on Xilinx ZCU104

[![Project Report](https://img.shields.io/badge/Report-EC573_Project_Report.pdf-blueviolet.svg)](./docs/523EC0001_523EC0012_Project_Report.pdf)
[![Presentation](https://img.shields.io/badge/Slides-Project_PPT.pdf-9cf.svg)](./docs/523EC0001_523EC0012_Project_PPT.pdf)
[![Literature Survey](https://img.shields.io/badge/Survey-Literature_Survey.pdf-informational.svg)](./docs/FPGA_Based_System_Design_Project.pdf)
[![EDA Tool](https://img.shields.io/badge/EDA-AMD%20Vivado%202023.2%20%2F%202025.2-blue.svg)](https://www.xilinx.com/products/design-tools/vivado.html)
[![Target Device](https://img.shields.io/badge/FPGA-Zynq%20UltraScale%2B%20XCZU7EV--2FFVC1156E-green.svg)](https://www.xilinx.com/products/boards-and-kits/zcu104.html)
[![Clock](https://img.shields.io/badge/PL%20Clock-148.5%20MHz%20(WNS%20%2B1.097%20ns)-orange.svg)](./reports/impl/impl_timing.rpt)
[![Video](https://img.shields.io/badge/HDMI%20TX-720p60%203x%20GTH%20(742.5%20Mb%2Fs)-brightgreen.svg)](./src/hdmi/hdmi_gth_tx.v)
[![Sim Verified](https://img.shields.io/badge/Vivado%20xsim-3%20Testbenches%20PASS-brightgreen.svg)](./vivado_simulation/README.md)

A complete, end-to-end **hardware–software co-design real-time neural spike-sorting accelerator and dual-monitor verification system** implemented on the **AMD/Xilinx ZCU104 Evaluation Kit (`xczu7ev-ffvc1156-2-e`)**. The programmable logic (PL) fabric executes a time-multiplexed 4-channel, `30.000 kSps` fixed-point processing chain at **`148.5 MHz`** (**63-tap symmetric bandpass FIR $\to$ Nonlinear Energy Operator (NEO) $\to$ 32-sample peak-aligned window buffer $\to$ 3D PCA projection ROM $\to$ $K=3$ multiplier-free L1 online clustering**) alongside an **autonomous CPU-free `1280x720@60Hz` HDMI dashboard** over **3x GTH gigabit transceivers (`742.5 Mb/s/lane`)**, an **AXI4 64-bit DDR4 ARGB1555 framebuffer alpha compositor + hardware mouse cursor**, and **Digilent Analog Discovery 2 (AD2)** instrumentation pins.

Every Verilog RTL source (`src/`), testbench (`sim/`), constraint (`constrs/`), ARM64 C Lite-OS GUI (`sw/`), Python/Tcl/Shell script (`scripts/`), and simulation runner (`vivado_simulation/`) is cleanly **comment-free**, paired with openable Vivado project files ([`Neural_Spike_2.xpr`](./Neural_Spike_2.xpr)), full behavioral `xsim` simulation logs & waveform database, 11 standard neurophysiology benchmark datasets (`samples/`), ready-to-deploy bitstreams/ELFs (`output/`), implementation reports (`reports/`), research-paper block diagrams (`images/architecture/`), project PDFs (`docs/`), and live hardware demonstration captures (`images/demo/` & `images/vivado/`).

---

## Table of Contents

1. [Project Highlights & Key Specifications](#1-project-highlights--key-specifications)
2. [System & SoC Block Architecture](#2-system--soc-block-architecture)
3. [Complete Hardware RTL Architecture (Pipeline, Video & HW/SW Stack)](#3-complete-hardware-rtl-architecture-pipeline-video--hwsw-stack)
   - [3.1 5-Stage Spike-Sorting Pipeline (`spike_sort_pipeline`)](#31-5-stage-spike-sorting-pipeline-spike_sort_pipeline)
   - [3.2 CPU-Free 720p60 Dashboard, AXI4 DDR4 Overlay & GTH HDMI TX](#32-cpu-free-720p60-dashboard-axi4-ddr4-overlay--gth-hdmi-tx)
   - [3.3 Hardware/Software Co-Design Stack & AXI4-Lite Register Map (`0x8000_0000`)](#33-hardwaresoftware-co-design-stack--axi4-lite-register-map-0x8000_0000)
   - [3.4 Mathematical Formulation & Latency Budget](#34-mathematical-formulation--latency-budget)
4. [Vivado Synthesis & Implementation Results (Data Blocks & Reports)](#4-vivado-synthesis--implementation-results-data-blocks--reports)
   - [4.1 Master Implementation Sign-Off Data Block (`zcu104_hdmi_top`)](#41-master-implementation-sign-off-data-block-zcu104_hdmi_top)
   - [4.2 Resource Utilization, Timing & Power Breakdown](#42-resource-utilization-timing--power-breakdown)
   - [4.3 Vivado Design, Floorplan & Power Captures](#43-vivado-design-floorplan--power-captures)
5. [Complete Vivado Behavioral Simulation Suite (`vivado_simulation/`)](#5-complete-vivado-behavioral-simulation-suite-vivado_simulation)
6. [11-Dataset Benchmarks & Live ZCU104 Hardware Demonstration](#6-11-dataset-benchmarks--live-zcu104-hardware-demonstration)
7. [Documentation, Presentation, Report & Literature Survey](#7-documentation-presentation-report--literature-survey)
8. [Repository File Hierarchy](#8-repository-file-hierarchy)
9. [Vivado Simulation, Rebuild & ZCU104 Hardware Replication Guide](#9-vivado-simulation-rebuild--zcu104-hardware-replication-guide)
10. [Honest Scope & Known Engineering Notes](#10-honest-scope--known-engineering-notes)
11. [Author Information](#11-author-information)

---

## 1. Project Highlights & Key Specifications

| Parameter / Subsystem | Specification / Verified Value |
| :--- | :--- |
| **Target SoC & Board** | AMD/Xilinx Zynq UltraScale+ MPSoC (`xczu7ev-ffvc1156-2-e`) — **ZCU104 Evaluation Kit** |
| **EDA & Runtime Suite** | AMD Vivado **2023.2 / 2025.2** (`xsim`, IP Integrator), Vitis **2023.2**, Ubuntu PYNQ Linux (`aarch64`), Lite-OS v2.0 C |
| **Neural Input Channels & Rate** | **4 channels**, `16-bit` signed PCM, **`30.000 kSps`** (`4,950` clock cycles per sample @ `148.5 MHz`) |
| **Signal-Processing Chain** | `63-tap` symmetric FIR (`300 Hz–3 kHz`) $\to$ NEO ($\psi[n]=x^2[n]-x[n-1]x[n+1]$) $\to$ `32-sample` window $\to$ `3x32` PCA ROM $\to$ $K=3$ L1 clustering |
| **Neuron Classes & Adaptation** | `U1` (FS-GABA Interneuron), `U2` (RS-Glutamate Pyramidal), `U3` (IB-Cortical Burster); shift update $\alpha = 2^{-4}$ |
| **System Clocks** | `clk_pl_0 = 100.0 MHz` (AXI), `clk_proc = 148.500 MHz` (Pipeline), `clk_tmds_pix = 74.250 MHz` (720p60), `clk_pl_1 = 25.0 MHz` |
| **Dual Independent Monitors** | **Monitor 1:** Hardware-rendered `1280x720@60Hz` HDMI via 3x `GTHE4` (`742.5 Mb/s/lane`) + PS ARGB1555 overlay + `J96` USB mouse<br>**Monitor 2:** Digilent Analog Discovery 2 (AD2) PMOD0 telemetry (`ad2_spike_flag`, `ad2_valid`, `ad2_cluster_id`, `ad2_event_cnt`, `ad2_dac_pwm`) |
| **Timing Closure (`zcu104_hdmi_top`)** | **WNS = `+1.097 ns`**, **TNS = `0.000 ns`** (`0 / 69,446` failing), **WHS = `+0.009 ns`**, **WPWS = `+0.543 ns`** |
| **Resource Utilization** | **`21,125` LUTs (`9.17%`)**, **`31,576` FFs (`6.85%`)**, **`18` BRAM36 (`5.77%`)**, **`11` DSP48E2 (`0.64%`)**, **`3` GTH (`15.0%`)** |
| **Power & Thermal Headroom** | Total On-Chip Power: **`3.968 W`** (`Dynamic: 3.212 W`, `Static: 0.756 W`), **$T_J = 28.9\,^\circ\text{C}$**, Max Ambient `96.1 °C` |
| **Benchmark Dataset Coverage** | **11 standard CSV datasets** (`samples/*.csv`, `4,096` frames = `136.5 ms` each) + Built-in RTL 4-channel LFSR/ROM generator |
| **Verification Status** | **3 active Vivado `xsim` testbenches PASS**, Bitstream/XSA/BOOT.bin built, live ZCU104 HDMI + USB mouse demo verified |

---

## 2. System & SoC Block Architecture

The architecture partitions deterministic real-time DSP and video rasterization inside the Zynq UltraScale+ PL fabric while delegating board clock configuration (`IDT 8T49N241`, `TI SN65DP159`), dataset BRAM streaming, USB mouse (`J96` `evdev`) input, and interactive HUD rendering to the quad-core ARM Cortex-A53 running PYNQ Linux and **NeuralSpike Lite-OS v2.0**.

### Figure 1: End-to-End Hardware–Software Co-Design & ZynqMP PS8–PL Interconnect Architecture

![System and SoC Block Architecture](./images/architecture/neural_spike_system_soc_architecture.png)

*(Editable Dia source: [`neural_spike_system_soc_architecture.dia`](./images/architecture/neural_spike_system_soc_architecture.dia))*

1. **PS8 Control & Runtime (`pynq_run.py` + `sw/neural_spike_os`)**: Programs `neural_spike_hdmi.bit`, configures `IDT 8T49N241` (`0x6C`, `148.5 MHz`) and `TI SN65DP159` (`0x5C`) over `fmch_axi_iic`, allocates a `1280x720` ARGB1555 CMA framebuffer in DDR4 (`1,843,200` bytes), streams 11 CSV datasets into dual-clock BRAM via `M_AXI_HPM0_FPD`, and reads live telemetry at `0x8000_0000`.
2. **PL Spike-Sorting Core (`neural_spike_top` @ `148.5 MHz`)**: Time-multiplexes a single 63-tap FIR MAC across 4 channels (`5.09%` of the `4,950`-cycle budget), executes NEO spike detection, 32-sample peak alignment, 3D PCA projection, and L1 nearest-centroid clustering, and emits deterministic `ad2_*` hardware strobes.
3. **PL 720p60 Video & DDR4 Overlay (`dashboard_renderer` + `axi_fb_overlay` + `hdmi_gth_tx`)**: Draws real-time 4-channel traces, 2D PCA scatter points, firing-rate bars, and telemetry directly in logic, alpha-composites the PS UI overlay (`bit[15]=1` opaque / `bit[15]=0` transparent) plus a `16x16` hardware cursor, and serializes 3x 10-bit TMDS lanes at `742.5 Mb/s/lane` via `GTHE4_CHANNEL` primitives.

---

## 3. Complete Hardware RTL Architecture (Pipeline, Video & HW/SW Stack)

### 3.1 5-Stage Spike-Sorting Pipeline (`spike_sort_pipeline`)

![5-Stage Neural Spike Sorting Pipeline Architecture](./images/architecture/neural_spike_pipeline_architecture.png)

*(Editable Dia source: [`neural_spike_pipeline_architecture.dia`](./images/architecture/neural_spike_pipeline_architecture.dia))*

* **Signal Source & MUX ([`spike_gen.v`](./src/spike_sorting/spike_gen.v), [`axi_dataset_ctrl.v`](./src/axi/axi_dataset_ctrl.v))**: Arbitrates via `ext_active_in` between the internal 4-channel LFSR+ROM synthetic generator (`spike_gen`, 3 distinct spike waveforms per channel) and the 64 KB dual-clock BRAM streamer (`axi_dataset_ctrl`) paced at `30.000 kSps` (`RATE_DIV = 4950` @ `148.5 MHz`).
* **Stage 1 — Symmetric Bandpass FIR ([`bandpass_fir.v`](./src/spike_sorting/bandpass_fir.v))**: 63-tap linear-phase bandpass filter (`300 Hz – 3.0 kHz`), storing `32` unique 18-bit signed coefficients (`h[k] = h[62-k]`) and a `256 x 16-bit` delay BRAM (`64` samples/channel). Executes `32` symmetric MAC cycles per incoming sample (`4 x 63` effective taps = `252` MACs/tick) on a single shared 48-bit accumulator (`DSP48E2`). Group delay: `31` samples (`1.033 ms`).
* **Stage 2 — Nonlinear Energy Operator Detector ([`neo_detector.v`](./src/spike_sorting/neo_detector.v))**: Computes $\psi[n-1] = x^2[n-1] - x[n-2] \cdot x[n]$ over a 3-stage pipeline (`6` cycles = `40.4 ns`), tracks an exponential moving-average threshold $\mu_\psi[n] = \mu_\psi[n-1] + 2^{-8}(\psi[n] - \mu_\psi[n-1])$, scales by selectable sensitivity $C \in \{4, 8, 16, 24\}$ (`sens_sel[1:0]`), and enforces a `30`-sample (`1.0 ms`) refractory lockout.
* **Stage 3 — Peak-Aligned Waveform Buffer ([`waveform_buffer.v`](./src/spike_sorting/waveform_buffer.v))**: Maintains a `64`-sample circular buffer per channel (`256 x 16-bit`), captures `8` pre-peak + `1` peak + `23` post-peak samples (`32` total) upon detection (`0.800 ms` post-peak collection wait), and bursts the aligned vector via a round-robin readout FSM.
* **Stage 4 — PCA Feature Projection Engine ([`feature_extract.v`](./src/spike_sorting/feature_extract.v))**: Subtracts stored mean waveform $\mu[n]$ and projects onto 3 fixed 32-tap 16-bit principal-component ROM vectors (`W0`, `W1`, `W2`) in parallel 40-bit MAC accumulators, emitting `[feat_1, feat_2, feat_3]` in `~35` clocks.
* **Stage 5 — Multiplier-Free L1 Online Clustering ([`online_cluster.v`](./src/spike_sorting/online_cluster.v))**: Computes Manhattan distance $d_k = \sum_{j=1}^3 |f_j - c_{k,j}|$ across $K=3$ centroids (`U1 FS-GABA`, `U2 RS-Glut`, `U3 IB-Burst`), assigns $\hat{k} = \arg\min_k d_k$, and adapts the winning centroid via a pure right-shift update ($\alpha = 2^{-4} = 1/16$).

---

### 3.2 CPU-Free 720p60 Dashboard, AXI4 DDR4 Overlay & GTH HDMI TX

![720p60 Hardware Dashboard, AXI4 Overlay & GTH HDMI TX Architecture](./images/architecture/neural_spike_hdmi_video_architecture.png)

*(Editable Dia source: [`neural_spike_hdmi_video_architecture.dia`](./images/architecture/neural_spike_hdmi_video_architecture.dia))*

* **Video Timing & Autonomous 4-Panel Renderer ([`hdmi_timing_gen.v`](./src/hdmi/hdmi_timing_gen.v), [`dashboard_renderer.v`](./src/display/dashboard_renderer.v))**: Generates CEA-861 `1280x720@60Hz` (`1650 x 750` total @ `74.25 MHz`) and composites 4 live PL sub-panels: [`strip_chart.v`](./src/display/strip_chart.v) (4-channel scrolling waveforms), [`scatter_plot.v`](./src/display/scatter_plot.v) (2D `f1` vs `f2` PCA cluster map), [`bar_chart.v`](./src/display/bar_chart.v) (real-time `U1..U3` firing rates), and [`telemetry_hud.v`](./src/display/telemetry_hud.v) (using [`char_rom.v`](./src/display/char_rom.v) & [`color_palette.v`](./src/display/color_palette.v)).
* **64-Bit AXI4 DDR4 Framebuffer Overlay + Cursor ([`axi_fb_overlay.v`](./src/axi/axi_fb_overlay.v))**: Issues `14,400` 16-beat × 8-byte read bursts per frame (`1,843,200` bytes/frame) on `S_AXI_HP0_FPD`, crosses `100 MHz -> 74.25 MHz` via an XPM async FIFO, alpha-keys `ARGB1555` (`bit[15]=1` displays ARM Lite-OS UI, `bit[15]=0` passes PL graphs underneath), and draws a `16x16` hardware mouse cursor at 60 Hz.
* **GTH TMDS Serializer ([`hdmi_gth_tx.v`](./src/hdmi/hdmi_gth_tx.v), [`tmds_encoder.v`](./src/hdmi/tmds_encoder.v))**: Encodes `{R, G, B}` + `{VSYNC, HSYNC}` into three 10-bit DC-balanced TMDS streams, packs 2 pixels (`60` bits @ `37.125 MHz`) across an XPM gearbox FIFO into `gt_hdmi_tx` (`GTHE4_CHANNEL` `X0Y16..X0Y18`, QPLL0 `5.94 GHz`, `742.5 Mb/s/lane`), and drives differential `HDMI_TX_CLK_P/N` via `ODDRE1`.

---

### 3.3 Hardware/Software Co-Design Stack & AXI4-Lite Register Map (`0x8000_0000`)

![Hardware/Software Co-Design Stack and AXI4-Lite Register Map](./images/architecture/neural_spike_sw_cosim_architecture.png)

*(Editable Dia source: [`neural_spike_sw_cosim_architecture.dia`](./images/architecture/neural_spike_sw_cosim_architecture.dia))*

| Byte Offset (`0x8000_0000 +`) | Register / Bank | Access | Description |
| :--- | :--- | :---: | :--- |
| `0x0000` | `REG_CTRL` | R/W | `[0]=ext_enable`, `[1]=ext_loop`, `[2]=rst_ptr` (W1P) |
| `0x0004` | `REG_EXT_LEN` | R/W | `[12:0]` active dataset length (`1..4096`, default `4096`) |
| `0x0008` | `REG_RATE_DIV` | R/W | `[15:0]` `clk_proc` cycles per sample (`4950` = `30.000 kSps` @ `148.5 MHz`) |
| `0x0010` | `REG_STATUS` | RO | `[12:0]=cur_rd_idx`, `[16]=ext_active` |
| `0x0014..0x0020` | `TOTAL_SPIKES`, `COUNT_U1..U3` | RO | Cumulative total spikes and per-neuron cluster counts |
| `0x0024` | `REG_RATES_PACKED` | RO | `[7:0]=rate_u1`, `[15:8]=rate_u2`, `[23:16]=rate_u3` (Hz) |
| `0x0028` | `REG_LATENCY_CYC` | RO | `[15:0]` detect-to-classify cycles @ `148.5 MHz` |
| `0x002C` | `REG_VERSION_ID` | RO | Constant `0x4E533202` (`"NS2\x02"`) |
| `0x0030` | `REG_FB_BASE_ADDR` | R/W | 32-bit DDR4 physical address of `1280x720` ARGB1555 framebuffer |
| `0x0034` | `REG_FB_CTRL` | R/W | `[0]=fb_en`, `[1]=cursor_en`, `[2]=soft_pause`, `[3]=soft_rst`, `[6:5]=sens`, `[7]=sens_en`, `[8]=builtin` |
| `0x0038` | `REG_CURSOR_POS` | R/W | `[11:0]=cursor_x`, `[27:16]=cursor_y` |
| `0x003C` | `REG_FB_STATUS` | RO | `[0]=fb_act`, `[1]=frame_tog`, `[2]=underrun`, `[3]=pause`, `[4]=ext_act`, `[6:5]=eff_sens`, `[11:8]=dip_sw` |
| `0x0040..0x004C` | `CH0_SPIKES..CH3_SPIKES` | RO | Per-electrode spike counts (`CH0`–`CH3`) |
| `0x4000..0x7FFF` | `BRAM_BANK_A` | W | `4096 x 32-bit` `{CH1_i16, CH0_i16}` dual-clock sample memory |
| `0x8000..0xBFFF` | `BRAM_BANK_B` | W | `4096 x 32-bit` `{CH3_i16, CH2_i16}` dual-clock sample memory |

---

### 3.4 Mathematical Formulation & Latency Budget

| Stage / Metric | Mathematical Formulation / Value | Physical Source |
| :--- | :--- | :--- |
| **Symmetric FIR (`N=63`)** | $y[n] = \sum_{k=0}^{30} h[k]\big(x[n-k]+x[n-62+k]\big) + h[31]x[n-31]$ | Group delay: $(63-1)/(2 \cdot 30\,\text{kS/s}) = \mathbf{1.033\text{ ms}}$ |
| **NEO & Adaptive Threshold** | $\psi[n] = x^2[n] - x[n-1]x[n+1], \quad T[n] = C \cdot \mu_\psi[n], \; \alpha = 2^{-8}$ | `6` clock cycles (`40.4 ns` @ `148.5 MHz`) |
| **Aligned Window Wait** | $w = [x_{p-8}, \dots, x_p, \dots, x_{p+23}] \in \mathbb{Z}^{32}$ | `24` post-peak samples = **`0.800 ms`** (`800.4 us` in `xsim`) |
| **PCA Projection & L1 Cluster** | $f_j = \sum_{n=0}^{31} W_{j,n}(w[n]-\mu[n]), \quad \hat{k} = \arg\min_k \sum_{j=1}^3 |f_j - c_{k,j}|$ | `~38` clock cycles (`256 ns`), update $c_{\hat{k}} \mathrel{+}= (f - c_{\hat{k}}) \gg 4$ |
| **Total Algorithmic Latency** | Detect-to-Valid: **`~0.800 ms`** \| Peak-to-Valid: **`~1.833 ms`** | Verified in `tb_spike_sort_pipeline.v` |

---

## 4. Vivado Synthesis & Implementation Results (Data Blocks & Reports)

### 4.1 Master Implementation Sign-Off Data Block (`zcu104_hdmi_top`)

```text
+======================================================================================+
|           NEURAL SPIKE SORTING SOC (XCZU7EV-2FFVC1156E ZCU104) SIGN-OFF              |
+======================================================================================+
| Stage / Metric           | Verified Result                  | Source Report          |
+--------------------------+----------------------------------+------------------------+
| Post-Synth Utilization   | 20,071 LUT (8.71%), 25,198 FF    | reports/synth/         |
| (neural_spike_bd_wrapper)| 11 DSP48E2 (0.64%)               |   synth_utilization.rpt|
+--------------------------+----------------------------------+------------------------+
| Post-Impl Utilization    | 21,125 CLB LUTs (9.17%)          | reports/impl/          |
| (zcu104_hdmi_top)        |   - LUT as Logic : 20,997 (9.11%)|   impl_utilization.rpt |
|                          |   - LUT as Mem   :    128 (0.13%)| [36 DistRAM + 92 SRL]  |
|                          | 31,576 CLB Registers (6.85%)     | [0 Latches]            |
|                          |     18 RAMB36E2  (5.77%)         | [0 RAMB18 / 0 URAM]    |
|                          |     11 DSP48E2   (0.64%)         |                        |
|                          |    768 CARRY8 / 3,516 F7 / 1,048 F8 | 3 GTHE4 / 2 MMCM / 1 PS8|
+--------------------------+----------------------------------+------------------------+
| Post-Route Timing        | clk_proc   : 148.500 MHz (6.734ns)| reports/impl/          |
| (All Constraints MET)    | clk_pixel  :  74.250 MHz (13.468ns)|  impl_timing.rpt      |
|                          | WNS   : +1.097 ns | TNS: 0.000ns | [0 / 69,446 Failing]   |
|                          | WHS   : +0.009 ns | THS: 0.000ns | [0 / 69,438 Failing]   |
|                          | WPWS  : +0.543 ns | TPWS:0.000ns | [0 / 31,805 Failing]   |
+--------------------------+----------------------------------+------------------------+
| Power & Thermal Analysis | Total On-Chip Power : 3.968 W    | reports/impl/          |
| (Ambient = 25.0 C)       | Dynamic : 3.212 W (PS8: 2.639 W) |   impl_power.rpt       |
|                          |   GTH: 0.247W | PL Core: 0.174 W | [Clks 0.098W, MMCM 0.082W]|
|                          | Static  : 0.756 W                | [PL: 0.657W, PS: 0.099W]|
|                          | Junction Temp (T_J) : 28.9 C     | Eff T_JA : 1.0 C/W     |
|                          | Max Ambient         : 96.1 C     | Thermal Margin: 71.1 C |
+--------------------------+----------------------------------+------------------------+
| DRC & Bitstream Sign-Off | Critical/Error DRC : 0           | reports/impl/          |
|                          | Advisory Warnings  : 44 (DSP pipe)|  impl_drc.rpt         |
|                          | Outputs : .bit, .hwh, .xsa, BOOT | [output/ Ready]        |
+======================================================================================+
```

### 4.2 Resource Utilization, Timing & Power Breakdown

| Clock Domain | Period (ns) | Frequency (MHz) | Setup `WNS` (ns) | Hold `WHS` (ns) | Endpoints | Status |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **`clk_proc_unbuf` (Sorting Pipeline)** | `6.734` | `148.500` | **`+1.097`** | **`+0.012`** | `58,879` | `0 Failing` |
| **`clk_pl_0` (PS–PL AXI Interconnect)** | `10.000` | `100.000` | **`+5.509`** | **`+0.009`** | `5,278` | `0 Failing` |
| **`clk_tmds_pix_unbuf` (720p60 Video)** | `13.468` | `74.250` | **`+3.350`** | **`+0.019`** | `1,281` | `0 Failing` |
| **`gtwiz_userclk_tx_srcclk_out[0]`** | `26.936` | `37.125` | **`+24.789`** | **`+0.013`** | `548` | `0 Failing` |
| **`clk_pl_1` (GTH Free-Run Clock)** | `40.000` | `25.000` | **`+38.262`** | **`+0.025`** | `323` | `0 Failing` |

**Direct Raw Reports:**
* [`impl_utilization.rpt`](./reports/impl/impl_utilization.rpt) | [`impl_timing.rpt`](./reports/impl/impl_timing.rpt) | [`impl_power.rpt`](./reports/impl/impl_power.rpt) | [`impl_drc.rpt`](./reports/impl/impl_drc.rpt) | [`synth_utilization.rpt`](./reports/synth/synth_utilization.rpt) | [`synth_timing.rpt`](./reports/synth/synth_timing.rpt)

### 4.3 Vivado Design, Floorplan & Power Captures

| Vivado IP Integrator Block Design (`neural_spike_bd`) | Post-Implementation Project Summary (`WNS +1.097 ns`) |
| :---: | :---: |
| ![Vivado Block Design](./images/vivado/vivado_block_design.png) | ![Vivado Project Summary](./images/vivado/vivado_project_summary.png) |
| **XCZU7EV Placed & Routed Device Floorplan** | **Post-Implementation Power Analysis (`3.968 W`, `28.9 C`)** |
| ![Vivado Device Floorplan](./images/vivado/vivado_device_floorplan.png) | ![Vivado Power Analysis](./images/vivado/vivado_power_analysis.png) |

---

## 5. Complete Vivado Behavioral Simulation Suite (`vivado_simulation/`)

All active RTL testbenches were compiled and executed end-to-end on the comment-free source tree using **AMD Vivado Simulator (`xsim` 2025.2)**, with complete logs and waveform databases archived in [`vivado_simulation/`](./vivado_simulation).

| Testbench | Scope & Duration | Verified Results | Log |
| :--- | :--- | :--- | :--- |
| **[`tb_spike_sort_pipeline.v`](./sim/tb_spike_sort_pipeline.v)** | Full 5-stage sorting datapath (`45.000 ms`, `5,396` samples @ `150 MHz`) | **6 spikes detected** across all 4 channels (`CH0=2, CH1=1, CH2=2, CH3=1`), **6 features extracted**, **6 cluster assignments** (`C0=1, C1=1, C2=4`), exact **`800.4 us`** detect-to-feature window wait | [`sim_tb_spike_sort_pipeline.log`](./vivado_simulation/logs/sim_tb_spike_sort_pipeline.log) |
| **[`tb_axi_fb_overlay.v`](./sim/tb_axi_fb_overlay.v)** | `axi_dataset_ctrl` + `axi_fb_overlay` (`18.116 ms`, `100 MHz` AXI + `74.25 MHz` video) | `VERSION_ID = 4e533202`, `CH0_SPIKES = 31`, `FB_STATUS = 0x0000054b`, **`ALL TESTS PASSED`** | [`sim_tb_axi_fb_overlay.log`](./vivado_simulation/logs/sim_tb_axi_fb_overlay.log) |
| **[`tb_neural_spike_top.v`](./sim/tb_neural_spike_top.v)** | Full top-level PL (`MMCME4_BASE`, pipeline, `hdmi_timing_gen`, `dashboard_renderer`, `ad2_*`) | `dp_video_clk = 13.4680 ns` (**74.250 MHz**), `line_length = 1650`, `active_pixels = 1280`, `nonblack = 6395`, **`RESULT: PASS`** | [`sim_tb_neural_spike_top.log`](./vivado_simulation/logs/sim_tb_neural_spike_top.log) |

![Vivado Behavioral Simulation Waveform](./images/vivado/vivado_xsim_waveform.png)

* See [`vivado_simulation/README.md`](./vivado_simulation/README.md) for event-by-event timestamps and one-command re-execution (`vivado_simulation/run_all_simulations.ps1` / `.bat`).

---

## 6. 11-Dataset Benchmarks & Live ZCU104 Hardware Demonstration

### Benchmark Datasets (`samples/`)

11 formatted 4-channel, 16-bit signed `30.000 kSps` neurophysiology recordings (`4,096` frames = `136.5 ms` each, plus `neural_4ch_demo.csv` at `4,000` frames) are packaged in [`samples/`](./samples) and documented in [`samples/README_DATASETS.md`](./samples/README_DATASETS.md):
`neural_4ch_demo.csv`, `01_quiroga_easy1_snr20.csv`, `02_quiroga_easy2_snr12.csv`, `03_quiroga_difficult1_low_snr.csv`, `04_quiroga_difficult2_burst_drift.csv`, `05_tetrode_4ch_localized.csv`, `06_cortical_layer5_pyramidal.csv`, `07_hippocampal_ca1_sharp_burst.csv`, `08_interneuron_fast_gamma_40hz.csv`, `09_epileptiform_hyper_sync.csv`, `10_resting_baseline_quiet.csv`.

### Live ZCU104 Silicon & Lite-OS v2.0 HDMI Demonstration Captures

| ZCU104 Hardware Setup (`HDMI TX`, `J96` Mouse, `J10` GbE) | SSH Bring-Up (`./start_os.sh`: IDT Lock, GTH Lock, `0x4E533202`) |
| :---: | :---: |
| ![ZCU104 Hardware Setup](./images/demo/zcu104_hardware_setup.png) | ![SSH Lite-OS Startup](./images/demo/ssh_liteos_startup.png) |
| **Page 1 (`1:LIVE`) — Built-In FPGA Spike Generator** | **Page 1 (`1:LIVE`) — `06_cortical_layer5_pyramidal.csv`** |
| ![Page 1 Builtin](./images/demo/liteos_page1_live_builtin.png) | ![Page 1 Cortical](./images/demo/liteos_page1_live_cortical.png) |
| **Page 2 (`2:RESULTS`) — Electrophysiology Report (`36,537` Spikes, `E/I 1.62`)** | **Page 3 (`3:DATASETS`) — 11-Dataset Interactive BRAM Browser** |
| ![Page 2 Results](./images/demo/liteos_page2_results_report.png) | ![Page 3 Datasets](./images/demo/liteos_page3_datasets_browser.png) |
| **Page 4 (`4:BENCHMARK`) — Multi-Dataset Comparison Matrix** | **Page 1 (`1:LIVE`) — `02_quiroga_easy2_snr12.csv` (`6,160` Spikes)** |
| ![Page 4 Benchmark](./images/demo/liteos_page4_benchmark_matrix.png) | ![Page 1 Quiroga](./images/demo/liteos_page1_live_quiroga.png) |

#### Full Workstation & Dual-Screen Live Demonstration

![Lab Bench Full Demonstration](./images/demo/lab_bench_full_demo.png)

---

## 7. Documentation, Presentation, Report & Literature Survey

* **Formal EC573 Course Project Report**: [`523EC0001_523EC0012_Project_Report.pdf`](./docs/523EC0001_523EC0012_Project_Report.pdf) — Complete 17-page technical report covering mathematical formulation, literature comparison, RTL pipeline, HDMI/GTH TX, AD2 setup, STA/utilization/power, latency budget, and evidence review.
* **Project Presentation (34 Slides)**: [`523EC0001_523EC0012_Project_PPT.pdf`](./docs/523EC0001_523EC0012_Project_PPT.pdf).
* **Overview & Comprehensive Literature Survey**: [`FPGA_Based_System_Design_Project.pdf`](./docs/FPGA_Based_System_Design_Project.pdf) — Survey of neural spike-sorting algorithms (NEO, PCA, OSort, KiloSort, MountainSort, SpyKING CIRCUS) and ASIC/FPGA implementations.
* **Replication, Simulation & Board Manuals**:
  * [`SIMULATION_AND_REPLICATION_GUIDE.md`](./docs/SIMULATION_AND_REPLICATION_GUIDE.md)
  * [`HOW_TO_RUN_ON_BOARD.md`](./docs/HOW_TO_RUN_ON_BOARD.md)
  * [`COMMANDS_AND_QUICK_GUIDE.md`](./docs/COMMANDS_AND_QUICK_GUIDE.md)

---

## 8. Repository File Hierarchy

```text
FPGA-based-Real-Time-Neural-Spike-Sorting-on-Xilinx-ZCU104/
├── README.md                                        # Master Technical Documentation, Diagrams & Benchmarks
├── .gitignore                                       # Vivado / xsim / Python / OS Ignore Rules
├── Neural_Spike_2.xpr                               # Openable Vivado Project (ZCU104 XCZU7EV)
├── src/                                             # Comment-Free Verilog RTL Sources (22 modules)
│   ├── top/                                         # zcu104_hdmi_top.v, neural_spike_top.v
│   ├── spike_sorting/                               # spike_gen, bandpass_fir, neo_detector, waveform_buffer, feature_extract, online_cluster, spike_sort_pipeline
│   ├── display/                                     # dashboard_renderer, strip_chart, scatter_plot, bar_chart, telemetry_hud, char_rom, color_palette
│   ├── hdmi/                                        # hdmi_gth_tx, tmds_encoder, hdmi_timing_gen, hdmi_transmitter
│   └── axi/                                         # axi_dataset_ctrl, axi_fb_overlay
├── sim/                                             # Comment-Free Behavioral Testbenches (4x tb_*.v)
├── vivado_simulation/                               # Self-Contained Complete Simulation Workspace
│   ├── README.md                                    # Detailed Testbench Matrix & Event Breakdown
│   ├── run_all_simulations.ps1 / .bat               # Comment-Free Multi-Testbench xsim Runners
│   ├── xsim_behav/                                  # Pre-Built Vivado Behavioral Sim Files & .wdb Waveform
│   └── logs/                                        # Verified Raw xsim Execution Logs
├── constrs/zcu104_neural_spike.xdc                  # Comment-Free ZCU104 Pin & CDC Constraints
├── sw/                                              # Comment-Free ARM64 Lite-OS C Application & DP App
├── scripts/                                         # Comment-Free PYNQ Runtime, Shell, Tcl & Flash Scripts
├── samples/                                         # 11 Neural Spike CSV Benchmark Datasets + Manifest
├── output/                                          # Built .bit, .hwh, .xsa, BOOT.bin, fsbl.elf, pmufw.elf
├── reports/                                         # Post-Impl & Synth Timing, Utilization, Power & DRC Reports
├── docs/                                            # Project Report, PPT, Literature Survey PDFs & Guides
├── images/
│   ├── architecture/                                # Research-Paper Light-Color .png & .dia Diagrams (4x)
│   ├── vivado/                                      # Vivado Block Design, Summary, Floorplan, Power & xsim Captures
│   └── demo/                                        # ZCU104 Board, SSH Boot & Lite-OS 4-Page Live Captures
└── Neural_Spike_2.srcs/ .gen/ .runs/ .sim/          # Vivado Block Design, IP Cores, Synth/Impl Runs & GUI Sim
```

---

## 9. Vivado Simulation, Rebuild & ZCU104 Hardware Replication Guide

### A. Run All Behavioral Simulations (`xsim`)
```powershell
git clone https://github.com/sohan2311/FPGA-based-Real-Time-Neural-Spike-Sorting-on-Xilinx-ZCU104.git
cd FPGA-based-Real-Time-Neural-Spike-Sorting-on-Xilinx-ZCU104
powershell -ExecutionPolicy Bypass -File .\vivado_simulation\run_all_simulations.ps1
```
> **Windows Path-Length Note:** If cloning into a deep Windows directory, enable long paths (`git config --global core.longpaths true`) or map a virtual drive letter (`subst V: .` inside the cloned root) before opening `V:\Neural_Spike_2.xpr` in Vivado.

### B. Rebuild Hardware Bitstream (Vivado Batch Tcl)
```powershell
vivado -mode batch -source scripts\build_project.tcl -tclargs impl
```

### C. Launch on ZCU104 Over SSH (`PYNQ` + `HDMI TX` + `J96` USB Mouse)
```bash
ssh xilinx@172.16.72.41
cd ~/neural_spike_hdmi
./start_os.sh
```

---

## 10. Honest Scope & Known Engineering Notes

* **Input Sources & Ground Truth:** Behavioral simulations and live ZCU104 demonstrations operate on the internal RTL Poisson/LFSR generator (`spike_gen`) and the 11 pre-recorded/benchmark CSV datasets streamed via `axi_dataset_ctrl` BRAM. No physical analog front-end (AFE) chip or in-vivo micro-electrode array was connected, and Precision/Recall/F1 against a golden software spike sorter were not benchmarked in this submission.
* **Latency Accounting:** Formal RTL simulation (`tb_spike_sort_pipeline.v`) measures **`800.4 us`** from `spike_detected` to `feature_valid`/`cluster_valid` (dictated by the physical `24` post-peak samples at `30 kSps`) and **`~1.833 ms`** total peak-to-classification including the `31`-sample (`1.033 ms`) symmetric FIR group delay; the `441.3 us` readout on the live telemetry HUD originates from an earlier `REG_LATENCY_CYC` counter scaling in `spike_sort_pipeline.v`.
* **Analog Discovery 2 Instrumentation:** Dedicated physical PMOD0 (`J55`) telemetry outputs (`ad2_spike_flag`, `ad2_valid`, `ad2_cluster_id`, `ad2_event_cnt`, `ad2_dac_pwm`) are constrained, routed, and verified in `tb_neural_spike_top.v`; physical AD2 WaveForms oscilloscope captures are not archived in this repo.
* **Legacy Display Testbench:** [`sim/tb_dashboard_display.v`](./sim/tb_dashboard_display.v) targets an earlier standalone `hdmi_transmitter` port signature and is superseded by [`sim/tb_neural_spike_top.v`](./sim/tb_neural_spike_top.v).

---

## 11. Author Information

* **Sohan Maity** (`523EC0001`) — B.Tech + M.Tech (Dual Degree), ECE (Specialization: VLSI & Microelectronics), IIITDM Kurnool
* **Pranjal Upadhyay** (`523EC0012`) — B.Tech + M.Tech (Dual Degree), ECE (Specialization: VLSI & Microelectronics), IIITDM Kurnool
* **Faculty Advisor:** Dr. Vinay Kumar Tiwari, Department of Electronics and Communication Engineering, IIITDM Kurnool (`EC573: FPGA-Based System Design`)
* **GitHub:** [@sohan2311](https://github.com/sohan2311)
