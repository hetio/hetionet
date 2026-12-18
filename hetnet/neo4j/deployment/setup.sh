#!/bin/bash
# Install reviewed host scripts only. Leave OS, Docker and host accounts to
# the operator's normal provisioning process.
set -euo pipefail
cd "$(dirname "$0")"
command -v docker >/dev/null
command -v openssl >/dev/null
command -v certbot >/dev/null
dest=/usr/local/lib/hetionet
sudo install -d -o root -g root -m 0755 "$dest"
sudo install -o root -g root -m 0755 \
    run-docker.sh stop-docker.sh update-docker.sh install_ssl.sh sync-neo4j-ssl.sh "$dest/"
echo "Installed host scripts in $dest. Follow deployment/README.md before cutover."
