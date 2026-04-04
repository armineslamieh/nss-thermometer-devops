 # References:
  # https://docs.docker.com/language/golang/build-images/
  # https://dev.to/sadeedpv/creating-a-dockerfile-for-your-go-backend-20n5
  # https://tutorialedge.net/golang/go-multi-stage-docker-tutorial/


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

# Install curl for healthcheck
RUN apt-get update && apt-get install -y curl && rm -rf /var/lib/apt/lists/*

# Copy compiled binary from builder image
COPY --from=builder /app/app /app/app

EXPOSE 8000

CMD ["/app/app"]