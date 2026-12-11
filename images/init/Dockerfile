# One-shot jobs that prepare an emr-3-ai-hub stack. Each compose service picks its job by command:
#
#   restore-hiv-db probe|restore   reads or loads the HIV baseline into MariaDB
#   restore-hiv-baseline           pulls the HIV baseline artifact, restores the Elasticsearch
#                                  snapshot and stages the SQL dump and embedder files
#   configure-openmrs              reconciles OpenMRS roles, accounts and global properties once
#                                  the backend is up
#
# The jobs run as root because restore-hiv-baseline has to chown the shared data volumes.

FROM python:3.12-slim

RUN apt-get update && \
    apt-get install -y --no-install-recommends mariadb-client && \
    rm -rf /var/lib/apt/lists/*

COPY client-no-tls.cnf /etc/mysql/conf.d/client-no-tls.cnf
COPY restore-hiv-db.sh /usr/local/bin/restore-hiv-db
COPY restore-hiv-baseline.py /usr/local/bin/restore-hiv-baseline
COPY configure-openmrs.py /usr/local/bin/configure-openmrs

RUN chmod 0755 /usr/local/bin/restore-hiv-db /usr/local/bin/restore-hiv-baseline /usr/local/bin/configure-openmrs

LABEL org.opencontainers.image.source="https://github.com/openmrs/openmrs-contrib-ai-hub" \
      org.opencontainers.image.licenses="MPL-2.0"
