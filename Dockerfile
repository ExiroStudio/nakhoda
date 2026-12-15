# syntax=docker/dockerfile:1

FROM --platform=$BUILDPLATFORM oven/bun:1-slim AS frontend
WORKDIR /app/frontend

COPY frontend/package.json frontend/bun.lock ./
RUN bun install --frozen-lockfile

COPY frontend/ ./
RUN bun run build

FROM --platform=$BUILDPLATFORM golang:1.27-alpine AS backend
ARG TARGETOS
ARG TARGETARCH
WORKDIR /app

COPY go.mod go.sum ./
RUN go mod download

COPY . .
COPY --from=frontend /app/frontend/dist ./frontend/dist

RUN CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} \
    go build -trimpath -ldflags="-s -w" -o /out/nakhoda .

FROM gcr.io/distroless/static-debian12:latest
LABEL org.opencontainers.image.source="https://github.com/ExiroStudio/nakhoda"

WORKDIR /app
COPY --from=backend /out/nakhoda /usr/local/bin/nakhoda

EXPOSE 3000
ENTRYPOINT ["/usr/local/bin/nakhoda"]
