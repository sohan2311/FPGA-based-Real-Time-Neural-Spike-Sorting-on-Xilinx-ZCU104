import os
import shutil
import vitis

proj_dir = "D:/MTech_1st_Year/FPGA_Lab/Final_Project/Neural_Spike"

ws_dir = "D:/ns_ws"
xsa_path = os.path.join(proj_dir, "output", "neural_spike_dp.xsa")

print("======================================================================")
print("  BUILDING STANDALONE DISPLAYPORT APP AND BOOT.BIN (SHORT PATH)       ")
print("======================================================================")

if os.path.exists(ws_dir):
    print(f"Cleaning workspace: {ws_dir}...")
    shutil.rmtree(ws_dir, ignore_errors=True)
os.makedirs(ws_dir, exist_ok=True)

client = vitis.create_client()
client.set_workspace(path=ws_dir)

print(f"1. Creating Platform Component from {xsa_path}...")
platform = client.create_platform_component(
    name="zcu104_pfm",
    hw_design=xsa_path,
    os="standalone",
    cpu="psu_cortexa53_0",
    generate_dtb=False
)

print("2. Building Platform Component (FSBL, PMUFW, BSP)...")
platform.build()
print("   Platform built successfully!")

print("3. Creating Application Component dp_live_app...")
xpfm_file = os.path.join(ws_dir, "zcu104_pfm", "export", "zcu104_pfm", "zcu104_pfm.xpfm")
app = client.create_app_component(
    name="dp_app",
    platform=xpfm_file,
    domain="standalone_psu_cortexa53_0"
)

app_src_dir = os.path.join(ws_dir, "dp_app", "src")
src_main = os.path.join(proj_dir, "sw", "dp_live_app", "main.c")
dst_main = os.path.join(app_src_dir, "main.c")
print(f"4. Copying {src_main} -> {dst_main}...")
os.makedirs(app_src_dir, exist_ok=True)
shutil.copy2(src_main, dst_main)

print("5. Building Application dp_app.elf...")
app.build()
print("   Application built successfully!")

out_dir = os.path.join(proj_dir, "output")
os.makedirs(out_dir, exist_ok=True)

for root, dirs, files in os.walk(ws_dir):
    for f in files:
        if f.endswith(".elf"):
            full_path = os.path.join(root, f)
            print(f"   Found artifact: {f} at {full_path}")
            if "dp_app" in f or "dp_live_app" in f:
                shutil.copy2(full_path, os.path.join(out_dir, "dp_live_app.elf"))
            elif "fsbl" in f:
                shutil.copy2(full_path, os.path.join(out_dir, "fsbl.elf"))
            elif "pmufw" in f:
                shutil.copy2(full_path, os.path.join(out_dir, "pmufw.elf"))

print("======================================================================")
print("  ALL EMBEDDED COMPONENTS BUILT!")
print("======================================================================")
