# NeuralSpike Lite-OS — All Commands & Quick Reference

All verified commands for **Vivado 2023.2**, **Vitis 2023.2**, **SSH (`xilinx@172.16.72.41`)**, **J96 USB Mouse**, **11 Benchmark Datasets**, and **SD-Card Result Retrieval** on the **ZCU104** FPGA.


Vitis ---

D:\Vitis\2023.2\bin\vitis.bat -w D:\523EC0001_Sohan\Final_Project\Neural_Spike_2\vitis_unified_ws
---(First time only, run D:\Vitis\2023.2\bin\vitis.bat and click Migrate classic IDE workspace on vitis_ws → vitis_unified_ws; after that, the -w command opens normal Vitis 2023.2 directly into your workspace.)To jump straight to your src files or open the workspace in normal Vitis 2023.2 from PowerShell:

1. Open src Folder & Files Directly from PowerShell
powershell
# Go directly inside the workspace src folder in PowerShell:
cd D:\523EC0001_Sohan\Final_Project\Neural_Spike_2\vitis_ws\neural_spike_os\src
ls
# Open main.c or open the src folder in Windows Explorer:
ii .\main.c
explorer .

(The canonical editable C sources used by builds are also at D:\523EC0001_Sohan\Final_Project\Neural_Spike_2\sw\neural_spike_os.)

2. Open the Workspace Directly in Normal Vitis 2023.2 (Unified IDE)

Note: Only vitis_ws (Classic format) currently exists on disk. Run this one-time migration check first so vitis_unified_ws exists, then open it directly with -w:

powershell
# Launch normal Vitis 2023.2 Unified IDE (first time: click "Migrate classic IDE workspace" on vitis_ws -> vitis_unified_ws):
& "D:\Vitis\2023.2\bin\vitis.bat" -w "D:\523EC0001_Sohan\Final_Project\Neural_Spike_2\vitis_unified_ws"

Once vitis_unified_ws is migrated once, that same PowerShell line opens your workspace in normal Vitis 2023.2 every time, where neural_spike_os → Sources → src → main.c is right in the left panel.

## 1. ZCU104 Board Setup (UART/JTAG Not Needed for Demo)

- **`SW6` Boot Mode:** `ON, OFF, OFF, OFF` (`0xE` = MicroSD boot) — *required for PYNQ + SSH boot.*
- **`SW13` User DIP (`dip_sw[3:0]`):** Optional hardware threshold switches (all `OFF` recommended; sensitivity is controlled live from the GUI `SENS 4x..24x` button).
- **HDMI Cable:** Plug into **`J1 / P7` (top HDMI TX connector)** → Monitor (`1280×720@60Hz`).
- **USB Mouse:** Plug wired mouse or wireless receiver into **`J96` (USB Type-A)**.
- **Ethernet:** Plug into **`J10` (GbE RJ45)** on lab network (`172.16.72.41`).
- **UART/JTAG (`J164`):** Can stay **disconnected** during SSH operation and professor demo.

---

## 2. SSH Launch & Board Commands (PowerShell + ZCU104)

### Connect over SSH (from Windows PowerShell)
```powershell
ssh xilinx@172.16.72.41
```
*(Default password: `xilinx`)*

### Start the 4-Page Mouse-Controlled NeuralSpike Lite-OS
```bash
cd ~/neural_spike_hdmi
./start_os.sh
```
**Optional launch variations:**
```bash
# Start directly on a specific dataset:
./start_os.sh 01_quiroga_easy1_snr20.csv
./start_os.sh 09_epileptiform_hyper_sync.csv

# Start with internal FPGA synthetic spike generator:
./start_os.sh builtin
```

### View Saved Results in SSH (`~/neural_spike_hdmi/results/`)
```bash
ls -lh ~/neural_spike_hdmi/results/
cat ~/neural_spike_hdmi/results/latest_results.txt
cat ~/neural_spike_hdmi/results/latest_results.csv
cat ~/neural_spike_hdmi/results/benchmark_suite_report.txt
```

### List All 11 Installed Benchmark Datasets (`~/neural_spike_hdmi/datasets/`)
```bash
ls -lh ~/neural_spike_hdmi/datasets/
```

### Download Results Back to Windows PC (Run in Windows PowerShell)
```powershell
scp -r xilinx@172.16.72.41:~/neural_spike_hdmi/results ./zcu104_results
```

---

## 3. Lite-OS GUI Controls (J96 USB Mouse & SSH Keyboard)

### Top Navigation Tabs
| Tab | Mouse Click | SSH Key | Function |
| :--- | :--- | :---: | :--- |
| **`1:LIVE`** | Click **`[1:LIVE]`** | `1` | Real-time 4-channel traces, 2D PCA cluster plot, firing bars, **Brain Signal Detected** banner, hardware toggles (`PAUSE/RUN`, `SENS`, `SRC`, `RESET`, `EXPORT`) |
| **`2:RESULTS`** | Click **`[2:RESULTS]`** | `2` | Full text report (`U1 FS-GABA`, `U2 RS-Glutamate`, `U3 IB-Burster`, `CH0–CH3`, cortical state, `E/I Ratio`) + saved SD-card result browser |
| **`3:DATASETS`** | Click **`[3:DATASETS]`** | `3` | Click any of the 11 CSV datasets or `[BUILTIN]` to load into PL BRAM & sort immediately |
| **`4:BENCHMARK`** | Click **`[4:BENCHMARK]`** | `4` | Click **`RUN ALL DATASETS`** (or press `a`) to benchmark all 12 sources automatically and generate `benchmark_suite_report.txt` & `.csv` |

### Extra SSH Keyboard Shortcuts (While Lite-OS is Running)
- `a` — Run full automated multi-dataset Benchmark Suite
- `p` — Pause / Resume FPGA pipeline
- `s` — Cycle NEO sensitivity (`4x` → `8x` → `16x` → `24x`)
- `b` — Toggle Built-in FPGA Generator vs External BRAM dataset
- `r` — Reset spike counters
- `e` — Export snapshot right now to `~/neural_spike_hdmi/results/`
- `q` — Clean shutdown (disables overlay cleanly and saves latest results)

---

## 4. Vitis 2023.2 (One-Command Launch + Normal Unified IDE)

### Quick One-Command Launchers (`start_vitis.bat` & `start_vitis.ps1`)
From `D:\523EC0001_Sohan\Final_Project\Neural_Spike_2`:
```powershell
# PowerShell or CMD (recommended on Windows - no ExecutionPolicy or WSL needed):
.\start_vitis.bat

# Or PowerShell with Bypass:
powershell -ExecutionPolicy Bypass -File .\start_vitis.ps1

# Optional flags:
.\start_vitis.bat --rebuild      # Rebuild neural_spike_os.elf via XSCT first
.\start_vitis.bat --unified      # Open vitis_unified_ws in Vitis Unified IDE
.\start_vitis.bat --classic      # Open vitis_ws in Vitis Classic
```

### Quick One-Command Launchers (`start_vitis.bat` & `start_vitis.ps1`)
From `D:\523EC0001_Sohan\Final_Project\Neural_Spike_2`:
```powershell
# PowerShell or CMD (recommended on Windows - no ExecutionPolicy or WSL needed):
.\start_vitis.bat

# Or PowerShell with Bypass:
powershell -ExecutionPolicy Bypass -File .\start_vitis.ps1

# Optional flags:
.\start_vitis.bat --rebuild      # Rebuild neural_spike_os.elf via XSCT first
.\start_vitis.bat --unified      # Open vitis_unified_ws in Vitis Unified IDE
.\start_vitis.bat --classic      # Open vitis_ws in Vitis Classic
```

### A. Convert Once to a Native Vitis Unified IDE Workspace (Recommended)
Do this once inside **Vitis Unified IDE 2023.2** so next time you can open it directly with **Open Workspace** (no Classic needed):

1. Open **Vitis 2023.2** (normal **Vitis Unified IDE**).
2. On the **Welcome** tab under **Get Started**, click **`Migrate classic IDE workspace`**.
3. Select:
   - **Source (Classic Workspace):** `D:\523EC0001_Sohan\Final_Project\Neural_Spike_2\vitis_ws`
   - **Destination (New Unified Workspace):** `D:\523EC0001_Sohan\Final_Project\Neural_Spike_2\vitis_unified_ws`
4. Click **`Open Workspace`** when migration completes and choose `D:\523EC0001_Sohan\Final_Project\Neural_Spike_2\vitis_unified_ws`.
5. **From then on, every time you open normal Vitis 2023.2:**
   - Click **`File`** → **`Open Workspace...`** → pick `D:\523EC0001_Sohan\Final_Project\Neural_Spike_2\vitis_unified_ws` *(or in PowerShell run `D:\Vitis\2023.2\bin\vitis.bat -w D:\523EC0001_Sohan\Final_Project\Neural_Spike_2\vitis_unified_ws`)*.
   - In the left **Vitis Components** explorer, expand **`neural_spike_os`** → **`Sources`** → **`src`** → click **`main.c`**, **`axi_regs.h`**, **`font8x16.h`**.
   - To build in Unified IDE, select **`neural_spike_os`** under **FLOW** (bottom-left) and click **`Build`**.

### B. Or Create Fresh Inside Normal Vitis Unified IDE (Manual Click Path)
1. Click **`Create Platform Component`** → Name: `neural_spike_zcu104` → Hardware Design (`.xsa`): `D:\523EC0001_Sohan\Final_Project\Neural_Spike_2\output\neural_spike_hdmi.xsa` → OS: **`linux`**, Processor: **`psu_cortexa53`** → Build platform.
2. Click **`Examples`** / **`Create Embedded Application`** (select **Empty Application** on the `linux_psu_cortexa53` domain) → Name: `neural_spike_os`.
3. Import files from `D:\523EC0001_Sohan\Final_Project\Neural_Spike_2\sw\neural_spike_os\` (`main.c`, `axi_regs.h`, `font8x16.h`).
4. In **`Settings`** → **`UserConfig.cmake`**, link math library **`m`** (`-lm`), then click **`Build`** in the **FLOW** panel.

### C. Command-Line XSCT Build & Classic Fallback
```powershell
# Headless XSCT build (produces vitis_ws\neural_spike_os\Debug\neural_spike_os.elf):
D:\Vitis\2023.2\bin\xsct.bat scripts\build_vitis_os.tcl

# Optional: open existing XSCT workspace in Classic Vitis:
D:\Vitis\2023.2\bin\vitis.bat -classic -workspace D:\523EC0001_Sohan\Final_Project\Neural_Spike_2\vitis_ws
```

### D. Recompile Directly on ZCU104 via `gcc`
```bash
cd ~/neural_spike_hdmi
make -C sw clean all
cp sw/neural_spike_os ./neural_spike_os
```

---

## 5. Vivado 2023.2 Simulation & Hardware Build Commands (Windows PowerShell)

Run from `d:\523EC0001_Sohan\Final_Project\Neural_Spike_2`:

### 1. Run Top-Level 720p60 Video + Sorter Simulation (`xsim`)
```powershell
scripts\run_top_sim.bat
```

### 2. Run Framebuffer Overlay AXI Simulation (`tb_axi_fb_overlay.v`)
```powershell
mkdir -Force sim_run; pushd sim_run
D:\Vivado\2023.2\bin\xvlog.bat --nolog ..\src\axi\axi_fb_overlay.v ..\src\axi\axi_dataset_ctrl.v ..\sim\tb_axi_fb_overlay.v D:\Vivado\2023.2\data\verilog\src\glbl.v
D:\Vivado\2023.2\bin\xelab.bat --nolog -debug off -L unisims_ver -L xpm tb_axi_fb_overlay glbl -s tb_fb_snap
D:\Vivado\2023.2\bin\xsim.bat tb_fb_snap --nolog -R
popd
```

### 3. Rebuild Bitstream (`.bit`), `.hwh`, and `.xsa`
```powershell
D:\Vivado\2023.2\bin\vivado.bat -mode batch -source scripts\build_project.tcl -tclargs impl
```
Outputs placed in `output\`: `neural_spike_hdmi.bit`, `neural_spike_hdmi.hwh`, `neural_spike_hdmi.xsa`.

---

## 6. Deploying Updated Files from Windows to ZCU104 (`scp`)

```powershell
# Upload software + launch scripts:
scp scripts\pynq_run.py scripts\start_os.sh xilinx@172.16.72.41:~/neural_spike_hdmi/
scp sw\neural_spike_os\* xilinx@172.16.72.41:~/neural_spike_hdmi/sw/

# Upload bitstream + hardware handoff (if rebuilt in Vivado):
scp output\neural_spike_hdmi.bit output\neural_spike_hdmi.hwh xilinx@172.16.72.41:~/neural_spike_hdmi/

# Upload all 11 standard datasets:
scp samples\*.csv xilinx@172.16.72.41:~/neural_spike_hdmi/datasets/
```

---

## 7. Quick Troubleshooting Commands (on ZCU104 over SSH)

```bash
# 1. Verify J96 USB mouse receiver is detected & mapped to event0:
lsusb
ls -la /dev/input/by-id/

# 2. Check board Ethernet IP (if checking over UART J164):
ip -4 addr show eth0

# 3. Stop any stale background instance cleanly:
sudo pkill -9 -f neural_spike_os || true
sudo pkill -9 -f pynq_run.py || true

# 4. Run 1-second hardware telemetry test without launching GUI:
source /etc/profile.d/pynq_venv.sh && source /etc/profile.d/xrt_setup.sh
sudo -E /usr/local/share/pynq-venv/bin/python3 ~/neural_spike_hdmi/pynq_run.py ~/neural_spike_hdmi/neural_spike_hdmi.bit --stats 1.0
```
