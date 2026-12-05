import vitis
import inspect
client = vitis.create_client()
print("create_platform_component signature:")
print(inspect.signature(client.create_platform_component))
print("\ncreate_app_component signature:")
print(inspect.signature(client.create_app_component))
