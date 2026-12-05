import socket
import json

HOST = "167.172.193.63"  # The server's hostname or IP address
# HOST = "127.0.0.1"  # The server's hostname or IP address
# PORT = int(input("port number (probs 8072 if not testing)")) # The port used by the server
PORT = 8072 # The port used by the server

with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
    s.connect((HOST, PORT))
    while True:
        message = input("> ")
        if not message:
            continue
        package = json.dumps({"incoming" : message})
        s.sendall(package.encode())
        data = s.recv(2048)
        if data:
            print("coming from server:",data.decode())

print(f"Received {data!r}")