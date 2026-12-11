# The RefApp 3 chartsearch backend with an entrypoint for databases restored from the HIV baseline.
#
# This replaces the base image's own backend-init.sh, which seeds demo data and downloads
# embedder and GGUF weights the hub doesn't use: hiv-baseline-stage provides the data and the
# embedder, and the LLM runs outside OpenMRS.
#
# BASE_IMAGE floats with the nightly tag, so the build workflow rebuilds this image on a schedule.

ARG BASE_IMAGE=openmrs/openmrs-reference-application-3-backend:nightly-chartsearch
FROM ${BASE_IMAGE}

COPY backend-init.sh /usr/local/bin/ai-hub-backend-init.sh

ENTRYPOINT ["/bin/sh", "/usr/local/bin/ai-hub-backend-init.sh"]
