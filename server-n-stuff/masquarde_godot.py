import socket
import json

HOST = "167.172.193.63"  # The server's hostname or IP address
PORT = 8071  # The port used by the server

with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
    s.connect((HOST, PORT))
    package = json.dumps({"command" : "Getting status", "group_elements" : ["X","Y","Z"], "candidates" : ["X"]})
    s.sendall(package.encode())
    data = s.recv(1024)

print(f"Received {data!r}")


# godot outgoing
# {command : "start voting", group_number : 1, candidates : [X,Y,Z etc]}

# *godot voter timer goes off*

# godot outgoing
# {command : "get result"}

# godot incoming
# {winner : "X"}

# if we want to do live scoring could also throw in:
# godot outgoing
# {command : "get status"}

# godot incoming:
# {X : 30, Y : 43, Z : 2}