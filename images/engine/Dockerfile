# Builds openmrs-ai-engine (the engine/ subtree) against the med-agent-hub packages checked out in
# the vendor/med-agent-hub submodule, so the build never fetches them from GitHub.
#
# engine/pyproject.toml lists med-agent-core and med-agent-runtime as git URLs. Those two are
# installed from the submodule first, then the engine's remaining dependencies, then the engine
# itself with --no-deps. CI checks that the submodule commit matches the one pinned in
# engine/pyproject.toml.
#
# Build from the repository root: docker build -f images/engine/Dockerfile .

FROM python:3.12-slim AS builder

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    TIKTOKEN_CACHE_DIR=/opt/tiktoken_cache

RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:${PATH}"

WORKDIR /build

COPY vendor/med-agent-hub/packages/med-agent-core ./med-agent-core
COPY vendor/med-agent-hub/packages/med-agent-runtime ./med-agent-runtime
COPY engine/pyproject.toml engine/README.md ./engine/
COPY engine/src ./engine/src

RUN python - <<'EOF' > requirements.txt
import tomllib

with open("engine/pyproject.toml", "rb") as f:
    deps = tomllib.load(f)["project"]["dependencies"]
print("\n".join(d for d in deps if not d.startswith("med-agent-")))
EOF

RUN pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir ./med-agent-core ./med-agent-runtime -r requirements.txt && \
    pip install --no-cache-dir --no-deps ./engine && \
    pip check && \
    python -c "import tiktoken; tiktoken.get_encoding('o200k_base'); tiktoken.get_encoding('cl100k_base')"


FROM python:3.12-slim

ARG OPENMRS_AI_BUILD_REVISION=unknown

LABEL org.opencontainers.image.source="https://github.com/openmrs/openmrs-contrib-ai-hub" \
      org.opencontainers.image.licenses="MPL-2.0" \
      org.opencontainers.image.revision="${OPENMRS_AI_BUILD_REVISION}"

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:${PATH}" \
    TIKTOKEN_CACHE_DIR=/opt/tiktoken_cache \
    OPENMRS_AI_BUILD_REVISION=${OPENMRS_AI_BUILD_REVISION}

WORKDIR /app

COPY --from=builder /opt/venv /opt/venv
COPY --from=builder /opt/tiktoken_cache /opt/tiktoken_cache

RUN groupadd -g 65532 nonroot && \
    useradd -u 65532 -g 65532 -s /usr/sbin/nologin -M nonroot && \
    mkdir -p /app/models && \
    chown -R 65532:65532 /opt/tiktoken_cache /app/models

USER 65532:65532
EXPOSE 8080

CMD ["openmrs-ai-engine"]
