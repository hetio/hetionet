#!/bin/bash
# Start a previously staged release. Do not pull or create missing host paths.
set -euo pipefail
if [[ $# -ne 1 || ! $1 =~ ^[a-zA-Z0-9][a-zA-Z0-9./:_-]*@sha256:[a-f0-9]{64}$ ]]; then
    echo "Usage: $0 IMAGE@sha256:DIGEST" >&2
    exit 2
fi
exec docker run \
  --detach \
  --name=hetionet-container \
  --pull=never \
  --restart=unless-stopped \
  --stop-timeout=120 \
  --security-opt=no-new-privileges \
  --publish=443:7473 \
  --publish=7687:7687 \
  --mount=type=bind,source=/home/ubuntu/hetionet-data,target=/data \
  --mount=type=bind,source=/home/ubuntu/neo4j-logs,target=/logs \
  --mount=type=bind,source=/etc/hetionet/tls,target=/ssl,readonly \
  --env=HETIONET_REQUIRE_TLS=1 \
  --env=NEO4J_dbms_memory_pagecache_size=1g \
  --env=NEO4J_dbms_memory_heap_max__size=2g \
  "$1"
