# LiteLLM with the hub's model routes baked in, so the stack needs no config files on the host.

FROM ghcr.io/berriai/litellm:v1.113.2@sha256:c4f105ce8091b5db83d35af2a6774002e446ee72b5969761be475cb9f096993a

COPY config.yaml /app/config.yaml

LABEL org.opencontainers.image.source="https://github.com/openmrs/openmrs-contrib-ai-hub"

CMD ["--config", "/app/config.yaml", "--port", "4000"]
