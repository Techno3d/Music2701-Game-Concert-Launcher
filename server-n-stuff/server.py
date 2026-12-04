import asyncio
import json

from fastapi import FastAPI,APIRouter, Depends, status, HTTPException, Request
from fastapi.responses import FileResponse, StreamingResponse
import structs
from fastapi.middleware.cors import CORSMiddleware
from collections import Counter
from pathlib import Path


# players vote on selection 
# on broadcast, broadcast list of all optins, broadcast list of indices of discontinued ones
#eventually, broadcast halt voting


class Client_Queue:
    def __init__(self):
        self.clients = set()

    async def broadcast(self, data):
        message = json.dumps(data)

        for queue in self.clients:
            if queue.full():
                # Discard an old message if a client falls behind
                try:
                    queue.get_nowait()
                except asyncio.QueueEmpty:
                    pass

            queue.put_nowait(message)

class Server():
    def __init__(self):
        self.app_router = APIRouter()
        self.active_votes = dict()
        self.client_queues = None

        self.voting_session = False
        self.all_group_options = []
        self.disabled_options = []
        self.votes = Counter()

    def construct_api_routes(self):
        @self.app_router.get("/", status_code=status.HTTP_200_OK)
        async def index():
            frontend_dir = Path(__file__).resolve().parent / "frontend"
            return FileResponse(frontend_dir / "client.html")

        @self.app_router.post("/submit_vote", status_code=status.HTTP_200_OK)
        async def submit_vote(data: structs.Vote):
            print("got this from incoming vote:",data.vote)

            if data.vote not in self.votes:
                return
            self.votes[data.vote] += 1

        @self.app_router.get("/ping")
        async def ping():
            return {"status" : "ok"}
        
        @self.app_router.get("/events")
        async def events(request: Request):
            queue = asyncio.Queue(maxsize=150)
            hub = request.app.state.event_hub
            hub.clients.add(queue)

            async def event_stream():
                try:
                    yield "retry: 3000\n\n"
                    while not await request.is_disconnected():
                        try:
                            message = await asyncio.wait_for(queue.get(),timeout=15)
                            yield f"data: {message}\n\n"

                        except asyncio.TimeoutError:
                            yield ": keepalive\n\n"
                finally:
                    hub.clients.discard(queue)

            return StreamingResponse(
                event_stream(),
                media_type="text/event-stream",
                headers={
                    "Cache-Control": "no-cache",
                    "X-Accel-Buffering": "no",
                },
            )

        return self.app_router

    def broadcast_state(self):
        pass