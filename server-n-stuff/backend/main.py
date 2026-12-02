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

SOCKET_HOST = "127.0.0.1"
SOCKET_PORT = 8071

def launch_api(server):
    #set up server connection

    app = FastAPI()
    queues = s.Client_Queue()
    server.client_queues = queues
    app.state.event_hub = queues
    app.include_router(server.construct_api_routes())

    try:
        print("stated server adr: ",requests.get('https://api.ipify.org', timeout=3).content.decode('utf8'))
    except Exception:
        print("(could not look up public IP, continuing)")

    app.add_middleware(CORSMiddleware, allow_origins = ["*"], allow_methods = ["*"], allow_headers = ["*"])

    uvicorn.run(
        app=app,
        host="127.0.0.1",
        port=8888,
    )

def process_websocket_commands(data,server):
    jsoned_msg = json.loads(data)
    command = jsoned_msg["command"]

    message = b""

    match command:
        case "start voting":
            group_elements = jsoned_msg["group_elements"]
            candidates = jsoned_msg["candidates"]

            server.session_num += 1
            server.all_group_options = group_elements
            server.disabled_options = [ge for ge in group_elements if ge not in candidates]
            server.voting_session = True
            server.votes.clear()
            for i in candidates:
                server.votes[i] = 0

            server.broadcast_state()
        case "get result":
            server.voting_session = False
            message = json.dumps(server.votes.most_common(1)).encode()

            server.broadcast_state()
            print("Getting result")
        case "get status":
            message = json.dumps(server.votes.most_common()).encode()

            print("Getting status")
        case _ :
            print(f" unknown command: {command}")

    return message



def run_websocket_connection(server):
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind((SOCKET_HOST, SOCKET_PORT))
        s.listen()
        conn, addr = s.accept()
        with conn:
            print(f"Connected by {addr}")
            while True:
                data = conn.recv(2048)
                if not data:
                    break
                try:
                    result = process_websocket_commands(data,server)

                    if result:
                        conn.send(result)
                    else:
                        conn.send(b"Confirmed")

                except Exception as e:
                    print(f"issue with message: {bytes.decode(data)}\nException: {e}")

def main():
    server = s.Server()

    api_thread = threading.Thread(target=launch_api, args=[server])
    api_thread.daemon = True
    api_thread.start()

    run_websocket_connection(server)

    # while True:
    #     sleep(1)
    #     print("in here")
    #     asyncio.run(api.client_queues.broadcast("hello"))



if __name__ == "__main__":
    main()