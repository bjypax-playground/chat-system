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

Apply the manifest to OrbStack's Kubernetes cluster. The Deployment uses the published GHCR image pinned by digest.

```sh
orb start k8s
kubectl --context orbstack create namespace chat-system
kubectl --context orbstack apply -f deploy/chat-system.yaml
kubectl --context orbstack -n chat-system rollout status deployment/chat-system
kubectl --context orbstack -n chat-system port-forward service/chat-system 8000:8000
```

Create the namespace once. While port forwarding is running, open http://127.0.0.1:8000 in two tabs and send a message each way. The Deployment runs one Pod because the app keeps both chat connections in memory. To deploy a newer version, update the digest in `deploy/chat-system.yaml` and apply it again.

With port forwarding still running, use a separate terminal to check readiness and read the app logs.

```sh
curl -fsS http://127.0.0.1:8000/healthz
kubectl --context orbstack -n chat-system logs deployment/chat-system
```

The health endpoint returns `{"status":"ok"}`. Press Ctrl+C in the port-forward terminal when you're done.

## Publish a versioned image

Push a new version tag (for example, `v0.1.4`) from a commit on `main`. GitHub Actions runs Ruff and pytest for that commit, then publishes the Docker image to `ghcr.io/bjypax-playground/chat-system` for both Linux AMD64 and ARM64.

After publishing, the workflow commits the version and image digest to the Kubernetes manifest on `main`. Argo CD picks up that commit and deploys the exact image on OrbStack. The **Publish image** workflow summary shows the published digest.

## Deploy with Argo CD on OrbStack

With OrbStack Kubernetes running, install Argo CD and register the chat app:

```sh
kubectl --context orbstack create namespace argocd
kubectl --context orbstack -n argocd apply --server-side -f https://raw.githubusercontent.com/argoproj/argo-cd/v3.6.6/manifests/install.yaml
kubectl --context orbstack wait --for=condition=Established crd/applications.argoproj.io --timeout=60s
kubectl --context orbstack apply -f argocd/chat-system.yaml
kubectl --context orbstack -n argocd get application chat-system
```

Create the Argo CD namespace once. The Application watches `deploy/` on `main` and syncs changes to the local cluster. Pushing a new version tag starts the publish and deployment workflow. To restore the previous image, revert the automated manifest commit in Git. Use the same port-forward command above to test the app.

### Check the automatic smoke test

After the app is healthy, Argo CD runs a PostSync Job that checks `/healthz` and exchanges two WebSocket messages through the Kubernetes Service. It briefly uses both chat slots.

```sh
kubectl --context orbstack -n chat-system logs job/chat-smoke-test
```

The latest Job stays available until the next sync. If the test fails, Argo CD reports a failed sync operation. To restore the previous image, revert the deployment commit in Git.

### Open the Argo CD dashboard

Forward the Argo CD server to your Mac and leave the terminal running.

```sh
kubectl --context orbstack -n argocd port-forward svc/argocd-server 8080:443
```

Open [https://localhost:8080](https://localhost:8080). The default self-signed certificate may prompt a browser warning. Sign in as `admin` with your current password. For a fresh install, retrieve the initial password in a separate terminal.

```sh
kubectl --context orbstack -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath='{.data.password}' | base64 -d
```

Select **chat-system** to see its sync status, health, and deployed resources. Press Ctrl+C in the port-forward terminal when you're done.

## Azure AKS staging

Terraform defines a staging resource group and a single-node AKS cluster in [infra/aks](infra/aks/README.md). The guide covers Azure sign-in, local Terraform inputs, provider registration, and how to check regional and VM-family vCPU quotas before applying a plan. The next staging milestone is to provision AKS, then bootstrap Argo CD and verify chat through a port forward.
