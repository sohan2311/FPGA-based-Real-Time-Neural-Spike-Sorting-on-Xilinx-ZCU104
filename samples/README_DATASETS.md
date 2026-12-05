# Standard Neural Spike Sorting Benchmark Datasets (`samples/` -> SD `~/neural_spike_hdmi/datasets/`)

All datasets use signed 16-bit 4-channel integer format (`ch0,ch1,ch2,ch3`, `30.000 kSps` sample rate) formatted for the `axi_dataset_ctrl` 64 KB BRAM streamer and clickable directly inside **Tab `[3:DATASETS]`** of the **NeuralSpike Lite-OS** GUI on your HDMI monitor.

| # | Filename | Frames | Duration | Electrophysiology Profile & Expected Sorting Behavior |
| :- | :--- | -: | -: | :--- |
| 0 | *(Built-in FPGA Gen)* | Continuous | Continuous | Internal Verilog 4-channel Poisson cortical spike generator (`spike_gen.v`). |
| 1 | `neural_4ch_demo.csv` | 4,000 | 133.3 ms | Baseline 4-channel multi-unit demo (`U1` FS-GABA dominant + `U2`/`U3` bursts). |
| 2 | `01_quiroga_easy1_snr20.csv` | 4,096 | 136.5 ms | **Quiroga Wave_clus Easy1 (`SNR~20`)**: crisp noise floor, balanced `U1`/`U2`/`U3` templates. |
| 3 | `02_quiroga_easy2_snr12.csv` | 4,096 | 136.5 ms | **Quiroga Easy2 (`SNR~12`)**: elevated noise floor, Fast-Spiking `U1` dominant (~75%). |
| 4 | `03_quiroga_difficult1_low_snr.csv` | 4,096 | 136.5 ms | **Quiroga Difficult1 (Low SNR)**: heavy background noise challenging `U2` vs `U3` separation; tests NEO `SENS` scaling (`4x` vs `16x`). |
| 5 | `04_quiroga_difficult2_burst_drift.csv` | 4,096 | 136.5 ms | **Quiroga Difficult2 (Burst Attenuation)**: intrinsic `U3` spike amplitude decay across 3-spike bursts + `U1` interneurons. |
| 6 | `05_tetrode_4ch_localized.csv` | 4,096 | 136.5 ms | **4-Channel Tetrode Triangulation**: spatially localized spikes cycling `CH0`–`CH3` (`CH0..CH3` per-electrode balance). |
| 7 | `06_cortical_layer5_pyramidal.csv` | 4,096 | 136.5 ms | **Motor Cortex Layer 5 Pyramidal**: ~80% `U2` Regular-Spiking Glutamate Pyramidal dominance (high `E/I Ratio`). |
| 8 | `07_hippocampal_ca1_sharp_burst.csv` | 4,096 | 136.5 ms | **Hippocampal CA1 Sharp-Wave Bursts**: rhythmic 4-spike `U3` Intrinsic-Bursting complexes across all 4 tetrode sites. |
| 9 | `08_interneuron_fast_gamma_40hz.csv` | 4,096 | 136.5 ms | **PV+ Fast-Spiking Interneuron Gamma**: ~40–60 Hz synchronized `U1` FS-GABA inhibitory rhythm (low `E/I Ratio`). |
| 10 | `09_epileptiform_hyper_sync.csv` | 4,096 | 136.5 ms | **Pathological Hyper-Excitable Sync**: high-frequency multi-unit synchronous discharges triggering `SYNCHRONOUS HYPER-EXCITABLE` brain state. |
| 11 | `10_resting_baseline_quiet.csv` | 4,096 | 136.5 ms | **Quiet Resting Subthreshold Cortex**: sparse spontaneous spikes (`3` events/loop) validating `QUIET / SUBTHRESHOLD` state & low false-positive NEO rejection. |

