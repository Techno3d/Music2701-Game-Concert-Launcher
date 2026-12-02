import asyncio
import json

from fastapi import FastAPI,APIRouter, Depends, status, HTTPException, Request
from fastapi.responses import StreamingResponse
import structs
from fastapi.middleware.cors import CORSMiddleware
from collections import Counter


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
        self.session_num = 0
        self.loop = None

        self.voting_session = False
        self.all_group_options = []
        self.disabled_options = []
        self.votes = Counter()

    def construct_api_routes(self):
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
            self.loop = asyncio.get_running_loop()  # lets the socket thread reach this loop
            queue.put_nowait(json.dumps(self.state_payload()))  # new/reconnecting phones get current state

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

    def state_payload(self):
        opts = self.all_group_options
        return {
            "voting_status": self.voting_session,
            "session_num": self.session_num,
            "all_options": opts,
            "eliminated_options": [i for i, o in enumerate(opts) if o in self.disabled_options],
        }

    def broadcast_state(self):
        if self.loop and self.client_queues:
            asyncio.run_coroutine_threadsafe(
                self.client_queues.broadcast(self.state_payload()), self.loop)