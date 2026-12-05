\
\
\
\
\
\
\
\
\
\
\
\
\
\
\

import os
import shutil
import subprocess
import vitis

script_dir = os.path.dirname(os.path.abspath(__file__))
proj_dir = os.path.normpath(os.path.join(script_dir, ".."))
out_dir = os.path.join(proj_dir, "output")
xsa_path = os.path.join(out_dir, "neural_spike_dp.xsa")
app_src = os.path.join(proj_dir, "sw", "dp_live_app")

ws_dir = os.path.normpath(os.path.join(proj_dir, "..", "..", "ns2_ws"))

PLATFORM = "zcu104_pfm"
DOMAIN = "standalone_psu_cortexa53_0"
APP = "dp_app"

print("======================================================================")
print("  NEURAL_SPIKE_2 : VITIS 2023.2 STANDALONE DP APP + BOOT.BIN BUILD")
print(f"  XSA       : {xsa_path}")
print(f"  Workspace : {ws_dir}")
print("======================================================================")

if not os.path.isfile(xsa_path):
    raise SystemExit(f"ERROR: {xsa_path} not found - run scripts/build_project.tcl impl first")

if os.path.exists(ws_dir):
    print(f"Cleaning workspace: {ws_dir}...")
    shutil.rmtree(ws_dir, ignore_errors=True)
os.makedirs(ws_dir, exist_ok=True)

client = vitis.create_client()
client.set_workspace(path=ws_dir)

print("1. Creating Platform Component (standalone, A53-0, FSBL + PMUFW)...")
platform = client.create_platform_component(
    name=PLATFORM,
    hw=xsa_path,
    os="standalone",
    cpu="psu_cortexa53_0",
    domain_name=DOMAIN,
    is_pmufw_req=True,
)

print("2. Building Platform Component (FSBL, PMUFW, BSP)...")
platform.build()
print("   Platform built successfully!")

print(f"3. Creating Application Component {APP}...")
xpfm_file = os.path.join(ws_dir, PLATFORM, "export", PLATFORM, f"{PLATFORM}.xpfm")
try:
    app = client.create_app_component(name=APP, platform=xpfm_file,
                                      domain=DOMAIN, template="empty_application")
except Exception as exc:
    print(f"   (empty_application template not accepted: {exc}; using default)")
    app = client.create_app_component(name=APP, platform=xpfm_file, domain=DOMAIN)

print(f"4. Importing {app_src}\\main.c into the app...")
try:
    app.import_files(from_loc=app_src, files=["main.c"], dest_dir_in_cmp="src")
except Exception as exc:
    print(f"   import_files failed ({exc}); copying directly")
    os.makedirs(os.path.join(ws_dir, APP, "src"), exist_ok=True)
    shutil.copy2(os.path.join(app_src, "main.c"), os.path.join(ws_dir, APP, "src", "main.c"))

print(f"5. Building Application {APP}.elf...")
app.build()
print("   Application built successfully!")

os.makedirs(out_dir, exist_ok=True)
found = {}
for root, _dirs, files in os.walk(ws_dir):
    for f in files:
        if not f.endswith(".elf"):
            continue
        full = os.path.join(root, f)
        low = f.lower()
        if APP in low or "dp_live_app" in low:
            key = "dp_live_app.elf"
        elif "fsbl" in low:
            key = "fsbl.elf"
        elif "pmufw" in low:
            key = "pmufw.elf"
        else:
            continue

        if key not in found or os.path.getmtime(full) > os.path.getmtime(found[key]):
            found[key] = full

for key, full in found.items():
    print(f"   {key:16s} <- {full}")
    shutil.copy2(full, os.path.join(out_dir, key))

missing = [k for k in ("fsbl.elf", "pmufw.elf", "dp_live_app.elf") if k not in found]
if missing:
    raise SystemExit(f"ERROR: missing build artifacts: {missing}")

def p(name):
    return os.path.join(out_dir, name).replace("\\", "/")

bif = f"""//arch = zynqmp; split = false; format = BIN
the_ROM_image:
{{
    [fsbl_config] a53_x64
    [bootloader] {p('fsbl.elf')}
    [pmufw_image] {p('pmufw.elf')}
    [destination_device = pl] {p('neural_spike_dp.bit')}
    [destination_cpu = a53-0] {p('dp_live_app.elf')}
}}
"""
bif_path = os.path.join(out_dir, "boot.bif")
with open(bif_path, "w") as fh:
    fh.write(bif)

xilinx_vitis = os.environ.get("XILINX_VITIS", r"D:\Vitis\2023.2")
bootgen = os.path.join(xilinx_vitis, "bin", "bootgen.bat")
print(f"6. Running bootgen -> {p('BOOT.bin')}")
subprocess.run([bootgen, "-arch", "zynqmp", "-image", bif_path,
                "-o", os.path.join(out_dir, "BOOT.bin"), "-w", "on"], check=True)

print("======================================================================")
print("  ALL EMBEDDED COMPONENTS BUILT!  Artifacts in:", out_dir)
print("======================================================================")
vitis.dispose()
