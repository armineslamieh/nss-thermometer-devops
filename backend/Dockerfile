# Build stage
FROM golang:1.25.4 AS builder

WORKDIR /app

# Cache dependencies first
COPY go.mod go.sum ./
RUN go mod download

# Copy source and build binary
COPY . .
RUN go build -o app main.go

# Runtime stage
FROM debian:bookworm-slim

WORKDIR /app

# Copy compiled binary from builder image
COPY --from=builder /app/app /app/app

EXPOSE 8000

CMD ["/app/app"]