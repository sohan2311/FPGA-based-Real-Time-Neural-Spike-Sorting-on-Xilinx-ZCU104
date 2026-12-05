import vitis
client = vitis.create_client()
print("Client methods:")
for m in dir(client):
    if not m.startswith("_"):
        print(f"  {m}")
