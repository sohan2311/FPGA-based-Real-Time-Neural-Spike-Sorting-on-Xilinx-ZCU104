\
\
\

import os
import time
import subprocess

script_dir = os.path.dirname(os.path.abspath(__file__))
proj_dir = os.path.normpath(os.path.join(script_dir, ".."))
out_dir = os.path.join(proj_dir, "output")
boot_bin = os.path.join(out_dir, "BOOT.bin")
fsbl_elf = os.path.join(out_dir, "fsbl.elf")

program_flash = r"D:\Vitis\2023.2\bin\program_flash.bat"
xsdb = r"D:\Vitis\2023.2\bin\xsdb.bat"

print("======================================================================")
print("  AUTOMATED ZCU104 32MB QSPI FLASH PROGRAMMER")
print("======================================================================")
print("BOOT.bin :", boot_bin)
print("FSBL     :", fsbl_elf)
print("\nChecking board state on JTAG...")

cmd = [
    program_flash,
    "-f", boot_bin,
    "-fsbl", fsbl_elf,
    "-flash_type", "qspi-x4-single",
    "-verify",
    "-url", "tcp:localhost:3121"
]

print("Running command:")
print(" ".join(cmd))
res = subprocess.run(cmd)
print("\nReturn code:", res.returncode)
