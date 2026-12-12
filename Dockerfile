FROM golang:1.26.1-alpine3.23 AS builder
WORKDIR /src
COPY go.mod main.go ./
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/app .

FROM alpine:3.23.3 AS runtime
RUN addgroup -S app && adduser -S -G app app
COPY --from=builder /out/app /usr/local/bin/app
ENV PORT=8080
EXPOSE 8080
USER app
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 CMD wget -q -O /dev/null "http://127.0.0.1:${PORT}/health" || exit 1
ENTRYPOINT ["/usr/local/bin/app"]
