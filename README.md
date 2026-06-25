# Minimal CPU-Only Ollama

A lightweight CPU-only Ollama Docker image built from source.

## Why This Project Exists

The official Ollama Docker image is designed to support multiple hardware platforms and acceleration backends, including:

* CPU
* NVIDIA CUDA
* AMD ROCm
* JetPack / ARM variants

This broad compatibility comes at the cost of image size.

At the time this project was created:

| Image                 | Approximate Size |
| --------------------- | ---------------- |
| Official Ollama Image | ~3 GB            |
| This CPU-Only Build   | ~200 MB          |

This project reduces the image size by more than 90% by building and packaging only the components required for CPU inference.

The goals of this project are:

* Build a CPU-only Ollama image
* Reduce Docker image size from ~3 GB to ~200 MB
* Persist models outside the container
* Simplify deployment on CPU-only servers and VMs
* Eliminate unnecessary GPU-related binaries and dependencies
* Better understand the internals of how Ollama and `llama-server` work together

## Features

* CPU-only build
* Lightweight image (~200 MB)
* More than 90% smaller than the official image
* Persistent model storage
* Docker Compose support
* No GPU dependencies
* Models survive container recreation
* Fully compatible with the Ollama API

---

## Prerequisites

* Docker
* Docker Compose

Verify installation:

```bash
docker --version
docker compose version
```

---

## Project Structure

```text
.
├── Dockerfile
├── docker-compose.yml
└── README.md
```

Models are stored on the host machine under:

```text
~/ollama_models
```

---

## Build the Image

```bash
docker compose build --no-cache
```

---

## Start Ollama

```bash
docker compose up -d
```

Verify the container is running:

```bash
docker ps
```

View logs:

```bash
docker logs -f ollama
```

---

## Verify Ollama API

Once the container starts, verify that the API is reachable:

```bash
curl http://localhost:11434/api/tags
```

Expected response:

```json
{
  "models": []
}
```

or a list of previously downloaded models.

---

## Download a Sample Model

### Option 1: Qwen 2.5 Coder 1.5B

```bash
curl http://localhost:11434/api/pull \
  -d '{
    "model": "qwen2.5-coder:1.5b"
  }'
```

### Option 2: TinyLlama

```bash
curl http://localhost:11434/api/pull \
  -d '{
    "model": "tinyllama"
  }'
```

You can also download models from inside the container:

```bash
docker exec -it ollama ollama pull qwen2.5-coder:1.5b
```

---

## Verify Downloaded Models

```bash
curl http://localhost:11434/api/tags
```

Example response:

```json
{
  "models": [
    {
      "name": "qwen2.5-coder:1.5b"
    }
  ]
}
```

---

## Test Text Generation

Generate a simple Go program:

```bash
curl http://localhost:11434/api/generate \
  -d '{
    "model": "qwen2.5-coder:1.5b",
    "prompt": "Write a hello world program in Go",
    "stream": false
  }'
```

Example response:

```json
{
  "response": "package main ..."
}
```

Another example:

```bash
curl http://localhost:11434/api/generate \
  -d '{
    "model": "qwen2.5-coder:1.5b",
    "prompt": "Explain Docker volumes in simple terms",
    "stream": false
  }'
```

---

## Interactive Usage

Start an interactive session:

```bash
docker exec -it ollama ollama run qwen2.5-coder:1.5b
```

---

## Persistent Model Storage

Downloaded models are stored on the host machine:

```text
~/ollama_models
```

The Docker volume mapping mounts:

```text
~/ollama_models
```

to:

```text
/root/.ollama
```

inside the container.

This ensures models are preserved across:

* Container restarts
* Image rebuilds
* Container recreation

---

## Verify Runtime Artifacts

To verify that the CPU runner and shared libraries are available:

```bash
docker exec -it ollama ls -lah /usr/local/lib/ollama
```

Expected files include:

```text
llama-server
libggml.so
libllama.so
libggml-cpu-*.so
```

---

## Check Image Size

```bash
docker image ls
```

or

```bash
docker image ls | grep ollama
```

Example:

```text
REPOSITORY   TAG      SIZE
ollama       latest   ~200MB
```

---

## Size Comparison

```text
Official Ollama Image    ≈ 3 GB
This CPU-Only Image      ≈ 200 MB
Reduction                > 90%
```

The reduction is achieved by:

* Excluding CUDA runtimes
* Excluding ROCm runtimes
* Excluding JetPack-specific components
* Building only the CPU inference runner (`llama-server`)
* Using a minimal runtime image (`debian:bookworm-slim`)

---

## Troubleshooting

### `llama-server binary not found`

Ensure the runtime image copies:

```text
/src/build/llama-server-cpu/bin/
```

to:

```text
/ usr/local/lib/ollama/
```

The Ollama daemon expects the CPU runner and shared libraries to be available in that location.

### Models Not Persisting

Verify the volume mapping:

```bash
docker inspect ollama
```

Confirm that:

```text
~/ollama_models
```

is mounted to:

```text
/root/.ollama
```

inside the container.

### Verify Container Health

```bash
docker ps
docker logs -f ollama
```

Verify the API:

```bash
curl http://localhost:11434/api/tags
```

---

## Key Learning

Building the Go binary alone is not sufficient.

Ollama requires both:

1. The `ollama` daemon binary
2. The `llama-server` runtime and its shared libraries

The `llama-server` CPU runner must be built separately using CMake and copied into `/usr/local/lib/ollama`, otherwise inference requests will fail with:

```text
llama-server binary not found
```

---

## License

This project builds upon the Ollama open-source project. Refer to the Ollama repository for licensing and attribution information.
