\
\
\
\
\
\
\
\

import argparse
import os
import subprocess
import sys
import time
import numpy as np

from pynq import MMIO, Overlay, allocate
from pynq.lib import AxiGPIO
from pynq.lib.iic import AxiIIC
from pynq.lib.video.clocks import DP159, IDT_8T49N24

REFCLK_HZ = 148500000
LINE_RATE_HZ = 742500000

DATASET_DEFAULT_BASE = 0x80000000
DATASET_SPAN = 0x10000
REG_CTRL = 0x0000
REG_EXT_LEN = 0x0004
REG_RATE_DIV = 0x0008
REG_STATUS = 0x0010
REG_TOTAL_SPIKES = 0x0014
REG_COUNT_U1 = 0x0018
REG_COUNT_U2 = 0x001C
REG_COUNT_U3 = 0x0020
REG_RATES = 0x0024
REG_LATENCY = 0x0028
REG_VERSION = 0x002C
BANK_A_WORD_OFF = 0x4000 // 4
BANK_B_WORD_OFF = 0x8000 // 4
BRAM_DEPTH = 4096
HALF_DEPTH = BRAM_DEPTH // 2
EXPECTED_VERSION_LEGACY = 0x4E533201
EXPECTED_VERSION_OS = 0x4E533202
SUPPORTED_VERSIONS = (EXPECTED_VERSION_LEGACY, EXPECTED_VERSION_OS)

def decode_status(val: int) -> dict:
    return {
        "idt_lol": bool(val & 0x1),
        "hpd": bool(val & 0x2),
        "gth_tx_done": bool(val & 0x4),
        "tx_mmcm_locked": bool(val & 0x8),
    }

def find_dataset_base(ol: Overlay) -> int:
    for d in (getattr(ol, "mem_dict", {}), getattr(ol, "ip_dict", {})):
        for name, info in d.items():
            if "DATASET" in name.upper():
                return int(info.get("phys_addr", DATASET_DEFAULT_BASE))
    return DATASET_DEFAULT_BASE

def load_neural_file(path: str) -> np.ndarray:
    """Load .csv/.txt/.npy/.mat neural recording into (N, 4) int16 ADC counts."""
    ext = os.path.splitext(path)[1].lower()
    if ext == ".npy":
        arr = np.load(path)
    elif ext == ".mat":
        from scipy.io import loadmat
        mat = loadmat(path)
        cand = [v for k, v in mat.items() if not k.startswith("__") and isinstance(v, np.ndarray) and v.size > 100]
        if not cand:
            raise ValueError(f"No data array found in {path}")
        arr = max(cand, key=lambda x: x.size)
    else:

        try:
            arr = np.loadtxt(path, delimiter="," if ext == ".csv" else None)
        except ValueError:
            arr = np.loadtxt(path, delimiter="," if ext == ".csv" else None, skiprows=1)

    arr = np.asarray(arr)
    if arr.ndim == 1:
        arr = np.column_stack([arr, arr, arr, arr])
    elif arr.ndim == 2:
        if arr.shape[0] <= 4 and arr.shape[1] > 4:
            arr = arr.T
        if arr.shape[1] == 1:
            arr = np.repeat(arr, 4, axis=1)
        elif arr.shape[1] < 4:
            pad = np.repeat(arr[:, -1:], 4 - arr.shape[1], axis=1)
            arr = np.hstack([arr, pad])
        else:
            arr = arr[:, :4]
    else:
        raise ValueError(f"Unsupported array shape {arr.shape}")

    if np.issubdtype(arr.dtype, np.floating):
        arr = arr - np.median(arr, axis=0, keepdims=True)
        peak = float(np.percentile(np.abs(arr), 99.9)) or float(np.max(np.abs(arr))) or 1.0
        if peak < 200.0:
            arr = arr * (10000.0 / peak)
        arr = np.clip(arr, -32767.0, 32767.0).astype(np.int16)
    else:
        arr = np.clip(arr, -32768, 32767).astype(np.int16)
    return arr

def pack_banks(frames: np.ndarray):
    ch0 = frames[:, 0].astype(np.uint16).astype(np.uint32)
    ch1 = frames[:, 1].astype(np.uint16).astype(np.uint32)
    ch2 = frames[:, 2].astype(np.uint16).astype(np.uint32)
    ch3 = frames[:, 3].astype(np.uint16).astype(np.uint32)
    return (ch1 << 16) | ch0, (ch3 << 16) | ch2

def print_telemetry(ds: MMIO, label: str = "Live"):
    st = ds.read(REG_STATUS)
    tot = ds.read(REG_TOTAL_SPIKES)
    u1 = ds.read(REG_COUNT_U1)
    u2 = ds.read(REG_COUNT_U2)
    u3 = ds.read(REG_COUNT_U3)
    rates = ds.read(REG_RATES)
    lat = ds.read(REG_LATENCY) & 0xFFFF
    r1 = rates & 0xFF
    r2 = (rates >> 8) & 0xFF
    r3 = (rates >> 16) & 0xFF
    mode = "EXTERNAL" if (st & (1 << 16)) else "BUILTIN"
    print(
        f"[{label}] mode={mode} idx={st & 0x1FFF} | total={tot} "
        f"(U1={u1} [{r1}Hz], U2={u2} [{r2}Hz], U3={u3} [{r3}Hz]) | lat={lat/148.5:.1f}us"
    )

def stream_dataset(ds: MMIO, frames: np.ndarray, sample_rate_hz: int, loop: bool, wait_sec: float):
    ver = ds.read(REG_VERSION)
    if ver not in SUPPORTED_VERSIONS:
        raise RuntimeError(f"axi_dataset_ctrl VERSION mismatch: got 0x{ver:08X}")

    rate_div = max(300, int(round(REFCLK_HZ / float(sample_rate_hz))))
    ds.write(REG_RATE_DIV, rate_div)

    n = len(frames)
    if n <= BRAM_DEPTH:
        bank_a, bank_b = pack_banks(frames)
        ds.write(REG_CTRL, 0x4)
        ds.array[BANK_A_WORD_OFF : BANK_A_WORD_OFF + n] = bank_a
        ds.array[BANK_B_WORD_OFF : BANK_B_WORD_OFF + n] = bank_b
        ds.write(REG_EXT_LEN, n)
        ctrl_val = 0x3 if loop else 0x1
        ds.write(REG_CTRL, ctrl_val | 0x4)
        ds.write(REG_CTRL, ctrl_val)
        print(f"Loaded {n} frames ({n / sample_rate_hz * 1000:.1f} ms @ {sample_rate_hz} Hz, loop={loop}) into PL BRAM.")
        if wait_sec > 0:
            time.sleep(wait_sec)
            print_telemetry(ds, "Dataset")
        return

    print(f"Streaming {n} frames ({n / sample_rate_hz:.2f} s @ {sample_rate_hz} Hz) via 4K ping-pong BRAM...")
    pos = BRAM_DEPTH
    bank_a0, bank_b0 = pack_banks(frames[:BRAM_DEPTH])
    ds.write(REG_CTRL, 0x4)
    ds.array[BANK_A_WORD_OFF : BANK_A_WORD_OFF + BRAM_DEPTH] = bank_a0
    ds.array[BANK_B_WORD_OFF : BANK_B_WORD_OFF + BRAM_DEPTH] = bank_b0
    ds.write(REG_EXT_LEN, BRAM_DEPTH)
    ds.write(REG_CTRL, 0x7)
    ds.write(REG_CTRL, 0x3)

    expect_half = 1
    while pos < n:
        idx = ds.read(REG_STATUS) & 0x1FFF
        in_second = (idx >= HALF_DEPTH)
        if (expect_half == 1 and in_second) or (expect_half == 0 and not in_second):
            end = min(n, pos + HALF_DEPTH)
            chunk = frames[pos:end]
            if len(chunk) < HALF_DEPTH:
                pad = np.zeros((HALF_DEPTH - len(chunk), 4), dtype=np.int16)
                chunk = np.vstack([chunk, pad])
            ba, bb = pack_banks(chunk)
            off = 0 if expect_half == 1 else HALF_DEPTH
            ds.array[BANK_A_WORD_OFF + off : BANK_A_WORD_OFF + off + HALF_DEPTH] = ba
            ds.array[BANK_B_WORD_OFF + off : BANK_B_WORD_OFF + off + HALF_DEPTH] = bb
            pos = end
            expect_half ^= 1
        else:
            time.sleep(0.005)
    print("Finished streaming full dataset.")
    print_telemetry(ds, "StreamDone")

class SafeAxiIIC:
    """Wrapper around PYNQ AxiIIC preventing XIic_Send from hanging on wedged BB=1."""

    REG_ISR = 0x020
    REG_SOFTR = 0x040
    REG_CR = 0x100
    REG_SR = 0x104
    SR_BB = 0x04

    def __init__(self, iic_ip: dict):
        self._iic = AxiIIC(iic_ip)
        self._mmio = MMIO(int(iic_ip["phys_addr"]), 0x1000)

    def reset_bus(self):
        self._mmio.write(self.REG_SOFTR, 0x0000000A)
        time.sleep(0.02)
        isr = self._mmio.read(self.REG_ISR)
        if isr:
            self._mmio.write(self.REG_ISR, isr)

    def ensure_bus_free(self, timeout_s: float = 0.05):
        deadline = time.monotonic() + timeout_s
        while self._mmio.read(self.REG_SR) & self.SR_BB:
            if time.monotonic() >= deadline:
                print("      [IIC] Detected wedged Bus-Busy (SR.BB=1); issuing AXI IIC soft reset...", flush=True)
                self.reset_bus()
                break
            time.sleep(0.002)
        if self._mmio.read(self.REG_SR) & self.SR_BB:
            raise RuntimeError(f"AXI IIC bus remained busy after soft reset (SR=0x{self._mmio.read(self.REG_SR):x})")

    def send(self, address, data, length, option=0):

        if option == 0:
            self.ensure_bus_free()
        try:
            res = self._iic.send(address, data, length, option)
            if option == 0:
                time.sleep(0.002)
            return res
        except Exception:
            self.reset_bus()
            time.sleep(0.005)
            raise

    def receive(self, address, data, length, option=0):
        try:
            res = self._iic.receive(address, data, length, option)
            if option == 0:
                time.sleep(0.002)
            return res
        except Exception:
            self.reset_bus()
            time.sleep(0.005)
            raise

    def wait(self):
        try:
            self.ensure_bus_free(timeout_s=0.05)
            return self._iic.wait()
        except Exception:
            self.reset_bus()
            raise

    def __getattr__(self, name):
        return getattr(self._iic, name)

def init_hdmi(ol: Overlay) -> int:
    gpio_ip = ol.ip_dict["hdmi_ctrl_gpio"]
    ctrl_out = AxiGPIO(gpio_ip).channel1
    stat_in = AxiGPIO(gpio_ip).channel2
    iic = SafeAxiIIC(ol.ip_dict["fmch_axi_iic"])

    last_err = None
    for attempt in range(1, 4):
        print(f"[2/5] Resetting IDT 8T49N241 and holding GTH in reset (attempt {attempt}/3)...", flush=True)
        ctrl_out.write(0x0, 0xF)
        time.sleep(0.10)
        ctrl_out.write(0x1, 0xF)
        time.sleep(0.35)

        iic.reset_bus()

        try:
            print("[3/5] Programming IDT 8T49N241 (0x6C) for 148.5 MHz refclk...", flush=True)
            idt = IDT_8T49N24(iic, 0x6C)
            idt.set_clock(REFCLK_HZ, LINE_RATE_HZ)

            for _ in range(50):
                st = decode_status(stat_in.read())
                if not st["idt_lol"]:
                    break
                time.sleep(0.02)
            st = decode_status(stat_in.read())
            print(f"      IDT status after config: LOL={int(st['idt_lol'])} (0=locked), HPD={int(st['hpd'])}", flush=True)
            if st["idt_lol"]:
                print("WARNING: IDT_8T49N241_LOL_IN remained high; continuing to inspect GTH/DP159...", flush=True)

            print("[4/5] Configuring TI SN65DP159 (0x5C) HDMI 1.4 retimer for 742.5 Mbps...", flush=True)
            dp159 = DP159(iic, 0x5C)
            dp159.set_clock(REFCLK_HZ, LINE_RATE_HZ)
            last_err = None
            break
        except Exception as exc:
            last_err = exc
            print(f"      [IIC] Attempt {attempt} failed ({exc}); resetting AXI IIC and retrying...", flush=True)
            iic.reset_bus()
            time.sleep(0.10)

    if last_err is not None:
        print(f"ERROR: HDMI clock/retimer I2C init failed after retries: {last_err}", file=sys.stderr, flush=True)
        return 2

    print("[5/5] Releasing GTH TX reset FSM...", flush=True)
    ctrl_out.write(0x3, 0xF)

    for _ in range(100):
        st = decode_status(stat_in.read())
        if st["gth_tx_done"] and st["tx_mmcm_locked"]:
            break
        time.sleep(0.02)

    raw = stat_in.read()
    st = decode_status(raw)
    print(f"Final HDMI TX status (0x{raw:X}): {st}", flush=True)
    if not st["hpd"]:
        print("NOTE: HPD=0 — verify HDMI cable is plugged into ZCU104 HDMI TX (J1/P7) and monitor is powered.", flush=True)
    if st["gth_tx_done"] and st["tx_mmcm_locked"]:
        print("SUCCESS: 1280x720@60Hz Neural Spike Sorting Dashboard active on HDMI TX.", flush=True)
        return 0
    print("ERROR: GTH TX or TMDS MMCM failed to lock.", file=sys.stderr, flush=True)
    return 2

def main() -> int:
    parser = argparse.ArgumentParser(description="Run Neural Spike HDMI TX overlay & dataset feeder on PYNQ ZCU104")
    parser.add_argument(
        "bitstream",
        nargs="?",
        default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "neural_spike_hdmi.bit"),
        help="Path to neural_spike_hdmi.bit (with matching .hwh)",
    )
    parser.add_argument("--no-init", action="store_true", help="Keep current loaded bitstream/HDMI active (parse .hwh only)")
    parser.add_argument("--dataset", help="Path to .csv/.txt/.npy/.mat neural recording file to feed into FPGA")
    parser.add_argument("--source", choices=["builtin", "external"], help="Switch between built-in spike_gen and BRAM dataset")
    parser.add_argument("--rate", type=int, default=30000, help="Hardware playback sample rate in Hz (default 30000)")
    parser.add_argument("--no-loop", action="store_true", help="Do not loop external clip (single-shot)")
    parser.add_argument("--stats", type=float, default=1.0, help="Seconds to sample/print live FPGA sorting telemetry")
    parser.add_argument("--os", action="store_true", help="Allocate ARGB1555 CMA framebuffer and launch NeuralSpike Lite-OS GUI")
    parser.add_argument("--os-bin", help="Path to compiled neural_spike_os binary (default: ./neural_spike_os)")
    args = parser.parse_args()

    bit_path = os.path.abspath(args.bitstream)
    hwh_path = os.path.splitext(bit_path)[0] + ".hwh"
    if not os.path.exists(bit_path) or not os.path.exists(hwh_path):
        print(f"ERROR: Missing bitstream or .hwh:\n  bit: {bit_path}\n  hwh: {hwh_path}", file=sys.stderr)
        return 1

    print(f"[1/5] Loading overlay metadata: {bit_path} (download={not args.no_init})")
    ol = Overlay(bit_path, download=not args.no_init)

    rc = 0
    if not args.no_init:
        rc = init_hdmi(ol)

    ds_base = find_dataset_base(ol)
    ds = MMIO(ds_base, DATASET_SPAN)
    ver = ds.read(REG_VERSION)
    active_name = "Builtin FPGA Generator"
    active_frames = 4096

    if ver in SUPPORTED_VERSIONS:
        if args.source == "builtin":
            ds.write(REG_CTRL, 0x0)
            print("Switched FPGA input to BUILT-IN 4-channel synthetic generator.")
        elif args.source == "external":
            ds.write(REG_CTRL, 0x3)
            print("Switched FPGA input to EXTERNAL AXI BRAM dataset.")

        if args.dataset:
            frames = load_neural_file(args.dataset)
            if args.os and len(frames) > BRAM_DEPTH:
                frames = frames[:BRAM_DEPTH]
            stream_dataset(ds, frames, args.rate, not args.no_loop, 0.2 if args.os else args.stats)
            active_name = os.path.basename(args.dataset)
            active_frames = int(min(len(frames), BRAM_DEPTH))
        elif args.stats > 0 and not args.os:
            time.sleep(args.stats)
            print_telemetry(ds, "Telemetry")
    else:
        print(f"NOTE: axi_dataset_ctrl not responding at 0x{ds_base:08X} (got 0x{ver:08X}).")

    if args.os:
        if ver != EXPECTED_VERSION_OS:
            print(f"ERROR: Lite-OS requires bitstream VERSION 0x{EXPECTED_VERSION_OS:08X} (got 0x{ver:08X}).", file=sys.stderr)
            return 3
        workdir = os.path.dirname(bit_path)
        os_bin = args.os_bin or os.path.join(workdir, "neural_spike_os")
        if not os.path.exists(os_bin):
            print(f"ERROR: Compiled Lite-OS binary not found at {os_bin}. Run 'make -C sw' first.", file=sys.stderr)
            return 4

        fb_buf = allocate(shape=(720, 1280), dtype=np.uint16, cacheable=False)
        try:
            fb_buf[:] = 0
            phys = int(fb_buf.physical_address)
            print(f"[OS] Allocated 1280x720 ARGB1555 CMA FB at 0x{phys:08X}; launching {os_bin}...")
            proc = subprocess.run([os_bin, f"0x{phys:08X}", workdir, active_name, str(active_frames)])
            rc = proc.returncode
        finally:
            try:
                ds.write(0x0034, 0)
            except Exception:
                pass
            fb_buf.freebuffer()

    return rc

if __name__ == "__main__":
    raise SystemExit(main())
