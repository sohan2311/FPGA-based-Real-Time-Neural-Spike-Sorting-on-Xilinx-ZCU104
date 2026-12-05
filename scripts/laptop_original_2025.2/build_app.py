import os
import shutil
import vitis

proj_dir = "D:/MTech_1st_Year/FPGA_Lab/Final_Project/Neural_Spike"
ws_dir = "D:/ns_ws"

client = vitis.create_client()
client.set_workspace(path=ws_dir)

src_main = os.path.join(proj_dir, "sw", "dp_live_app", "main.c")
dst_main = os.path.join(ws_dir, "dp_app", "src", "main.c")
print(f"Copying {src_main} -> {dst_main}...")
shutil.copy2(src_main, dst_main)

print("Building Application component dp_app...")
app = client.get_component(name="dp_app")
app.build()
print("dp_app built successfully!")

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

print("ALL ELFs COPIED TO OUTPUT!")
