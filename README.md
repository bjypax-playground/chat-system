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

## Run on local Kubernetes

With OrbStack's Kubernetes cluster running, build the image in the `orbstack` Docker context and apply the manifests to the local cluster.

```sh
orb start k8s
docker --context orbstack build -t chat-system:k8s-dev .
kubectl --context orbstack create namespace chat-system
kubectl --context orbstack apply -f deploy/chat-system.yaml
kubectl --context orbstack -n chat-system rollout status deployment/chat-system
kubectl --context orbstack -n chat-system port-forward service/chat-system 8000:8000
```

Create the namespace once. While port forwarding is running, open http://127.0.0.1:8000 in two tabs and send a message each way. The Deployment runs one Pod because the app keeps both chat connections in memory. After rebuilding the image with the same tag, restart the Deployment to pick up the new build.

With port forwarding still running, use a separate terminal to check readiness and read the app logs.

```sh
curl -fsS http://127.0.0.1:8000/healthz
kubectl --context orbstack -n chat-system logs deployment/chat-system
```

The health endpoint returns `{"status":"ok"}`. Press Ctrl+C in the port-forward terminal when you're done.

## Publish a versioned image

Push a new version tag (for example, `v0.1.4`) from a commit on `main`. GitHub Actions runs Ruff and pytest for that commit, then publishes the Docker image to `ghcr.io/bjypax-playground/chat-system` for both Linux AMD64 and ARM64.

The **Publish image** workflow summary shows the image tag and digest. Use the digest when updating Kubernetes so it runs the exact image that was published.
