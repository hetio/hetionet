#!/bin/bash
# Stop gracefully and retain the container for rollback.
set -euo pipefail
docker stop --time 120 hetionet-container
