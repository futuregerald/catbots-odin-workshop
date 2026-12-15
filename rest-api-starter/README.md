# Brass Arcade Leaderboard REST API (`rest-api-starter/`)

A standalone, zero-dependency production REST API server written in pure Odin (`core:net`, `core:thread`, `core:sync`, `core:mem/virtual`, `core:crypto/hmac`, `core:encoding/json`), built to pair directly with **Catbot '86** (`starter-project/`) and **Brass Bastion Tower Defense** (`tower-defense-starter/`).

## Features
- **Hardened HTTP/1.1 Framing (`http.odin`):** 16 KiB header cap (`431`), 64 KiB body cap (`413`), strict RFC 9110 header-name validation, bare-LF and duplicate security-header rejection, HTTP request smuggling defense rejecting `Transfer-Encoding` and duplicate `Content-Length` (`400`), required `Host` on `HTTP/1.1`, slowloris receive deadlines, cumulative write deadlines, and security headers.
- **Per-Request `virtual.Arena` & Structured Routing (`router.odin`):** Zero-leak request arenas (`defer virtual.arena_destroy`), `X-Request-Id` correlation headers, sanitized request target logging, `Sec-Fetch-Site: cross-site` CSRF defense (`403`), and `union #shared_nil` + `or_return` validation (`400` / `422`).
- **Constant-Time HMAC-SHA256 & Bounded Peer-IP Rate Limiting (`auth.odin`):** Uses `hmac.sum(.SHA256, dst[:], msg, key)` + `crypto.compare_constant_time(...) == 1`, fail-closed `HMAC_SECRET` (>= 32 bytes, preferring env var over `--hmac-secret`, with explicit `--dev-insecure-default` permitted on loopback only), and a bounded mutex-guarded peer-IP Token Bucket (`MAX_RATE_LIMIT_BUCKETS = 1024`) returning `429 Too Many Requests` + `Retry-After`.
- **Bounded Atomic Persistence + SQLite C FFI Seam (`store.odin`):** `sync.RW_Mutex` in-memory leaderboard capped at `MAX_SCORES = 1000` and persisted via randomized `0600` `O_CREAT|O_EXCL|O_NOFOLLOW|O_CLOEXEC` temp file + `fsync` + `os.rename`, with a documented `foreign import sqlite "system:sqlite3"` drop-in seam.
- **Production Operations (`main.odin`):** `GET /healthz`, built-in `--healthcheck` probe (zero `curl` dependency), `GET /readyz` (`200 -> 503` on `SIGTERM`/`SIGINT` graceful drain), lock-free atomic Prometheus `GET /metrics`, and ephemeral `:0` loopback integration tests (`api_test.odin`).

## Quickstart
```bash
# 1. Static check & full zero-leak integration test suite (+ AddressSanitizer)
odin check rest-api-starter -strict-style -vet
odin check rest-api-starter -debug -strict-style -vet
odin test rest-api-starter -debug -strict-style -vet
odin test rest-api-starter -debug -sanitize:address

# 2. Run locally on 127.0.0.1:8080 with an HMAC secret (>= 32 bytes) via env
export HMAC_SECRET="replace-with-32-plus-byte-random-secret-key!"
odin run rest-api-starter -debug -- --port 8080 --data-file /tmp/scores.json

# Or opt into the local-only dev default (refused on non-loopback hosts like 0.0.0.0):
odin run rest-api-starter -debug -- --host 127.0.0.1 --port 8080 --dev-insecure-default --data-file /tmp/scores.json
```

## Example `curl` Requests
```bash
# Liveness, readiness, and Prometheus metrics (plus built-in binary healthcheck)
curl -s http://127.0.0.1:8080/healthz
curl -s http://127.0.0.1:8080/readyz
curl -s http://127.0.0.1:8080/metrics
./brass-arcade-api --healthcheck

# Sign and submit a score with HMAC-SHA256
BODY='{"player":"kenji","game":"brass_bastion","score":12400}'
SIG=$(printf '%s' "$BODY" | openssl dgst -sha256 -hmac "$HMAC_SECRET" | awk '{print $2}')
curl -i -X POST http://127.0.0.1:8080/api/v1/scores \
  -H "Content-Type: application/json" \
  -H "X-Signature: sha256=${SIG}" \
  -d "$BODY"

# Query top scores
curl -s "http://127.0.0.1:8080/api/v1/scores?game=brass_bastion"
```

## Deployment
- **Reverse Proxy (`Caddyfile`):** Automatic TLS, HSTS, compression, `/readyz` health probing upstream to `127.0.0.1:8080`, and public `/metrics` blocked with `403` (scrape `/metrics` internally on loopback/VPC).
- **Container (`Dockerfile`):** Multi-stage Odin build running as non-root `appuser` (no `curl` in runtime image), requiring `HMAC_SECRET` (>= 32 bytes) via `-e HMAC_SECRET=...`, and using `HEALTHCHECK CMD ["/usr/local/bin/brass-arcade-api", "--healthcheck"]`.
