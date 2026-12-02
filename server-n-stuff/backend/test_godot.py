"""Stand-in for Godot. Run with:  python -i test_godot.py
Keeps ONE connection open (the server only accepts one)."""
import socket, json
s = socket.create_connection(("127.0.0.1", 8071))

def send(**msg):
    s.sendall(json.dumps(msg).encode())
    print("server replied:", s.recv(4096))

print('Ready. Try:  send(command="start voting", group_elements=["1","2","3","4"], candidates=["1","2","3","4"])')
