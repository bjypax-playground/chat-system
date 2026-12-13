# Chat System

A minimal one-to-one chat app built with FastAPI, Uvicorn, and WebSockets. The browser interface uses plain HTML, CSS, and JavaScript.

## Run locally

With uv and Python 3.12 installed, run:

```sh
uv sync --locked
uv run uvicorn server:app
```

Open http://127.0.0.1:8000 in two browser tabs and send a message from either tab.

To chat from the terminal, run this in two terminals while the server is running:

```sh
uv run python -m websockets ws://127.0.0.1:8000/ws
```

The server supports two connections at a time. Messages are relayed live and aren't stored.
