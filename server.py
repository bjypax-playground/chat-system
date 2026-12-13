from pathlib import Path

from fastapi import FastAPI, WebSocket, WebSocketDisconnect
from fastapi.responses import FileResponse

app = FastAPI()
clients: set[WebSocket] = set()


@app.get("/", include_in_schema=False)
async def index() -> FileResponse:
    return FileResponse(Path(__file__).with_name("index.html"))


@app.get("/healthz", include_in_schema=False)
async def health() -> dict[str, str]:
    return {"status": "ok"}


@app.websocket("/ws")
async def chat(socket: WebSocket) -> None:
    await socket.accept()
    if len(clients) >= 2:
        await socket.close(code=1008, reason="Chat is full")
        return

    clients.add(socket)
    try:
        while True:
            message = await socket.receive_text()
            peer = next((client for client in clients if client is not socket), None)
            if peer is None:
                await socket.send_text("No peer connected")
                continue
            try:
                await peer.send_text(message)
            except WebSocketDisconnect:
                clients.discard(peer)
                await socket.send_text("No peer connected")
    except WebSocketDisconnect:
        pass
    finally:
        clients.discard(socket)
