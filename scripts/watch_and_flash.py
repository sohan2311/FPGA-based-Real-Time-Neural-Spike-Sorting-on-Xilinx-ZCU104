import time
import subprocess
import sys

program_flash = r"D:\Vitis\2023.2\bin\program_flash.bat"
boot_bin = r"D:\523EC0001_Sohan\Final_Project\Neural_Spike_2\output\BOOT.bin"
fsbl_elf = r"D:\523EC0001_Sohan\Final_Project\Neural_Spike_2\output\fsbl.elf"

print("Waiting for ZCU104 board to power ON with SW6 in JTAG mode (0000)...", flush=True)

for attempt in range(1, 60):
    try:
        proc = subprocess.run([program_flash, "-jtagtargets"], capture_output=True, text=True, timeout=15)
        out = proc.stdout
        if "xczu7" in out or "arm_dap" in out:
            print("\n[SUCCESS] Board detected on JTAG!", flush=True)
            print(out, flush=True)
            print("Beginning flash programming...", flush=True)
            cmd = [
                program_flash,
                "-f", boot_bin,
                "-fsbl", fsbl_elf,
                "-flash_type", "qspi-x4-single",
                "-blank_check",
                "-verify",
                "-url", "tcp:localhost:3121"
            ]
            print("Running:", " ".join(cmd), flush=True)
            res = subprocess.run(cmd)
            sys.exit(res.returncode)
        else:
            print(f"[{attempt}/60] Board power is still OFF... please switch SW1 ON (SW6 = 0000).", flush=True)
    except Exception as e:
        print(f"Error checking targets: {e}", flush=True)
    time.sleep(3)

print("[TIMEOUT] Board was not powered on within the timeout.", flush=True)
sys.exit(1)
