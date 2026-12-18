#!/bin/bash
# Only stage a reviewed release. A pull failure must leave the service running.
set -euo pipefail
if [[ $# -ne 1 || ! $1 =~ ^[a-zA-Z0-9][a-zA-Z0-9./:_-]*@sha256:[a-f0-9]{64}$ ]]; then
    echo "Usage: $0 IMAGE@sha256:DIGEST" >&2
    exit 2
fi
docker pull "$1"
echo "Staged $1. Follow deployment/README.md to test and replace the container."
