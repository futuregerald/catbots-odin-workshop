# Brass Arcade Leaderboard REST API (`rest-api-starter/`)

A standalone, zero-dependency production REST API server written in pure Odin (`core:net`, `core:thread`, `core:sync`, `core:mem/virtual`, `core:crypto/hmac`, `core:encoding/json`), built to pair directly with **Catbot '86** (`starter-project/`) and **Brass Bastion Tower Defense** (`tower-defense-starter/`).

## Features
- **Hardened HTTP/1.1 Framing (`http.odin`):** 16 KiB header cap (`431`), 64 KiB body cap (`413`), HTTP request smuggling defense rejecting `Transfer-Encoding` and duplicate `Content-Length` (`400`), slowloris receive deadlines, and security headers.
- **Per-Request `virtual.Arena` & Structured Routing (`router.odin`):** Zero-leak request arenas (`defer virtual.arena_destroy`), `X-Request-Id` correlation headers, `Sec-Fetch-Site: cross-site` CSRF defense (`403`), and `union #shared_nil` + `or_return` validation (`400` / `422`).
- **Constant-Time HMAC-SHA256 & Token-Bucket Rate Limiting (`auth.odin`):** Uses `hmac.sum(.SHA256, dst[:], msg, key)` + `crypto.compare_constant_time(...) == 1` and a mutex-guarded per-client Token Bucket returning `429 Too Many Requests` + `Retry-After`.
- **Atomic Persistence + SQLite C FFI Seam (`store.odin`):** `sync.RW_Mutex` in-memory leaderboard persisted via atomic temp-file + `os.rename`, with a documented `foreign import sqlite "system:sqlite3"` drop-in seam.
- **Production Operations (`main.odin`):** `GET /healthz`, `GET /readyz` (`200 -> 503` on `SIGTERM`/`SIGINT` graceful drain), lock-free atomic Prometheus `GET /metrics`, and ephemeral `:0` loopback integration tests (`api_test.odin`).

## Quickstart
```bash
# 1. Static check & full zero-leak integration test suite (+ AddressSanitizer)
odin check rest-api-starter -strict-style -vet
odin check rest-api-starter -debug -strict-style -vet
odin test rest-api-starter -debug -strict-style -vet
odin test rest-api-starter -debug -sanitize:address

# 2. Run locally on 127.0.0.1:8080
odin run rest-api-starter -debug -- --port 8080 --hmac-secret "my-arcade-secret" --data-file /tmp/scores.json
```

## Example `curl` Requests
```bash
# Liveness, readiness, and Prometheus metrics
curl -s http://127.0.0.1:8080/healthz
curl -s http://127.0.0.1:8080/readyz
curl -s http://127.0.0.1:8080/metrics

# Sign and submit a score with HMAC-SHA256
BODY='{"player":"kenji","game":"brass_bastion","score":12400}'
SIG=$(printf '%s' "$BODY" | openssl dgst -sha256 -hmac "my-arcade-secret" | awk '{print $2}')
curl -i -X POST http://127.0.0.1:8080/api/v1/scores \
  -H "Content-Type: application/json" \
  -H "X-Signature: sha256=${SIG}" \
  -d "$BODY"

# Query top scores
curl -s "http://127.0.0.1:8080/api/v1/scores?game=brass_bastion"
```

## Deployment
- **Reverse Proxy (`Caddyfile`):** Automatic TLS, HSTS, compression, and `/readyz` health probing upstream to `127.0.0.1:8080`.
- **Container (`Dockerfile`):** Multi-stage Odin build running as non-root `appuser` with `HEALTHCHECK /healthz`.
