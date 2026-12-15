# Multi-stage production build for Brass Arcade Leaderboard API (Odin)
FROM debian:bookworm-slim AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl git clang llvm-dev build-essential \
    && rm -rf /var/lib/apt/lists/*

# Install Odin compiler from upstream release tarball or source
ARG ODIN_REF=dev-2026-12
RUN git clone --depth 1 --branch "${ODIN_REF}" https://github.com/odin-lang/Odin.git /opt/odin \
    && cd /opt/odin && make release-native \
    && ln -s /opt/odin/odin /usr/local/bin/odin

WORKDIR /src
COPY . /src/rest-api-starter
RUN mkdir -p /out && odin build /src/rest-api-starter -o:speed -strict-style -vet -out:/out/brass-arcade-api

FROM debian:bookworm-slim AS runtime

RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system --uid 10001 --create-home appuser \
    && mkdir -p /data && chown appuser:appuser /data

COPY --from=builder /out/brass-arcade-api /usr/local/bin/brass-arcade-api

USER appuser
WORKDIR /data
# Required at runtime: set HMAC_SECRET (>= 32 bytes), e.g. `-e HMAC_SECRET=...`
ENV PORT=8080 \
    DATA_FILE=/data/scores.json

EXPOSE 8080

HEALTHCHECK --interval=10s --timeout=2s --start-period=3s --retries=3 \
    CMD ["/usr/local/bin/brass-arcade-api", "--healthcheck"]

ENTRYPOINT ["/usr/local/bin/brass-arcade-api", "--host", "0.0.0.0"]
