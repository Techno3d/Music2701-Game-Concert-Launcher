import asyncio
from time import sleep
import json

from fastapi import FastAPI,APIRouter, Depends, status, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware

import server as s
import requests
import uvicorn
import socket, socketserver
import threading
from pathlib import Path
from fastapi.staticfiles import StaticFiles

SOCKET_HOST = "167.172.193.63"
# SOCKET_HOST = "127.0.0.1"
# SOCKET_HOST = "localhost"


stopped = False

rigged_vote_order = [
    "Rhythm Remix",
    "Project Sekai",
    "Geometry Dash Advanced",
    "Freaky Guitars",
    "Rhythm Builder",
    "Santas Minecart Ride",
    "Flutennis",
    "Rooftop Smash",
    "Acapella of Time",
    "Dolphin Shoals Remixed",
    "JRPG Melody",
]

def launch_api(server):
    #set up server connection

    app = FastAPI()
    queues = s.Client_Queue()
    server.client_queues = queues
    app.state.event_hub = queues
    app.include_router(server.construct_api_routes())
    frontend_dir = Path(__file__).resolve().parent / "frontend"
    app.mount("/", StaticFiles(directory=frontend_dir), name="frontend")

    print("stated server adr: ",requests.get('https://api.ipify.org').content.decode('utf8'))

    app.add_middleware(CORSMiddleware, allow_origins = ["*"], allow_methods = ["*"], allow_headers = ["*"])

    uvicorn.run(
        app=app,
        host=SOCKET_HOST,
        port=8888,
    )

def process_websocket_commands(jsoned_msg,server):
    command = jsoned_msg["command"]

    message = ""

    match command:
        case "start voting":
            group_elements = jsoned_msg["group_elements"]
            candidates = jsoned_msg["candidates"]

            server.all_group_options = group_elements
            server.disabled_options = [ge for ge in group_elements if ge not in candidates]
            server.optional_rigged_next = None
            voting_options = list(filter(lambda x: x not in server.disabled_options, server.all_group_options))
            for i in range(len(rigged_vote_order)):
                if rigged_vote_order[i] in voting_options:
                    server.optional_rigged_next = rigged_vote_order[i]
                    break
            server.voting_session = True
            server.encore_session = False
            server.session_num += 1
            server.votes.clear()
            for i in candidates:
                server.votes[i] = 1 if server.optional_rigged_next != None and i == server.optional_rigged_next else 0

            server.broadcast_state()
        case "get result":
            server.voting_session = False
            server.encore_session = False
            message = json.dumps({item[0]:item[1] for item in server.votes.most_common()})

            server.broadcast_state()
            print("Getting result")
        case "get status":
            message = json.dumps({item[0]:item[1] for item in server.votes.most_common()})

            print("Getting status")
        case "start encore":
            server.voting_session = False
            server.encore_session = True
            server.encore_votes = 0
            server.broadcast_state()
        case "get encore status":
            message = json.dumps({"votes": server.encore_votes})
        case "get encore result":
            server.encore_session = False
            server.voting_session = False
            message = json.dumps({"votes": server.encore_votes})
            server.broadcast_state()
        case _ :
            print(f" unknown command: {command}")
    return message
        
def run_tcp_socket_connection(server, port_n,pass_through_func=None):
    tcpServer = socket.socket(socket.AF_INET, socket.SOCK_STREAM) 
    tcpServer.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    tcpServer.settimeout(0.2) # timeout for listening
    tcpServer.bind((SOCKET_HOST, port_n)) # IP and PORT
    tcpServer.listen(1)

    while not stopped:
        try: 
            conn, addr = tcpServer.accept() 
        except socket.timeout:
            pass
        except:
            raise
        else:
            with conn:
                print(f"Connected by {addr}")
                while True:
                    jsoned_msg = ""

                    data = conn.recv(2048)
                    if not data:
                        break

                    try:
                        jsoned_msg = json.loads(data)
                    except json.JSONDecodeError:
                        print("failed to decode: ", data)
                        return ""
                    
                    # print(jsoned_msg)
                    # print(type(jsoned_msg))
                    if pass_through_func: #pass throguh for manual entry
                        jsoned_msg = pass_through_func(jsoned_msg["incoming"])
                        
                    # try:
                    result = process_websocket_commands(jsoned_msg,server)

                    if result:
                        print(result)
                        conn.send(result.encode())
                    elif pass_through_func:
                        conn.send(b"Confirmed")

                    # except Exception as e:
                    #     print(f"issue with message: {bytes.decode(data)}\nException: {e}")

def manual_to_tcp(message):
    new_message = message
    match message:
        case "get result" | "end voting":
            new_message = '{"command": "get result"}'
        case "get status":
            new_message = '{"command": "get status"}'
        case "get encore result" | "end encore":
            new_message = '{"command": "get encore result"}'
        case "get encore status":
            new_message = '{"command": "get encore status"}'
        case "start encore":
            new_message = '{"command": "start encore"}'
        case x if x.startswith("start vote "):
            options = x[len("start vote "):].split(', ')
            new_message = f'{{ "command": "start voting", "group_elements": {options}, "candidates": {options} }}'
            new_message = new_message.replace("'", '"')
        case _:
            new_message = '{"command" : "unkown"}'
    return json.loads(new_message)

def main():
    server = s.Server()

    api_thread = threading.Thread(target=launch_api, args=[server])
    api_thread.daemon = True
    api_thread.start()
    
    tcp_thread = threading.Thread(target=run_tcp_socket_connection, args=[server,8071])
    tcp_thread.daemon = True
    tcp_thread.start()
    tcp_thread = threading.Thread(target=run_tcp_socket_connection, args=[server,8072,manual_to_tcp])
    tcp_thread.daemon = True
    tcp_thread.start()

    while True:
        pass

        



if __name__ == "__main__":
    main()