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

## Run CI checks locally

From the project root, run the same lint and test commands as GitHub Actions.

```sh
uv sync --locked
uv run --no-sync ruff check .
uv run --no-sync python -m pytest
```

GitHub Actions runs these checks on pushes to `main` and pull requests targeting `main`. See the pull request's **Checks** tab for the results.

## Run with Docker

Start OrbStack on macOS, or use another Docker engine. Run `docker context show` to see which context the Docker CLI is using. With OrbStack selected, it prints `orbstack`. From the project root, build the image and start the container.

```sh
docker build -t chat-system:dev .
docker run --rm -p 127.0.0.1:8000:8000 chat-system:dev
```

Open http://127.0.0.1:8000 in two tabs and send a message each way. Press Ctrl+C in the Docker terminal to stop the container.
