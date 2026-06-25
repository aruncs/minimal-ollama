# =========================
# Builder
# =========================
FROM golang:1.26-bookworm AS builder

RUN apt-get update && apt-get install -y \
    build-essential \
    cmake \
    git \
    ca-certificates \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /src

# You can pin a version if desired
# ARG OLLAMA_VERSION=v0.12.2
# RUN git clone --depth 1 --branch ${OLLAMA_VERSION} \
#     https://github.com/ollama/ollama.git .

RUN git clone https://github.com/ollama/ollama.git .

# Generate sources
RUN go generate ./...

# Build llama-server CPU runner
RUN cmake -S llama/server --preset cpu && \
    cmake --build build/llama-server-cpu --parallel $(nproc)

# Build ollama daemon
RUN CGO_ENABLED=1 \
    go build \
    -trimpath \
    -ldflags="-s -w" \
    -o /out/ollama .

# =========================
# Runtime
# =========================
FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y \
    libstdc++6 \
    ca-certificates \
 && rm -rf /var/lib/apt/lists/*

# Ollama daemon
COPY --from=builder /out/ollama /usr/local/bin/ollama

# llama-server + ggml/llama shared libraries
COPY --from=builder \
    /src/build/llama-server-cpu/bin/ \
    /usr/local/lib/ollama/

# Persistent model storage location
VOLUME ["/root/.ollama"]

ENV OLLAMA_HOST=0.0.0.0:11434

EXPOSE 11434

ENTRYPOINT ["ollama"]
CMD ["serve"]