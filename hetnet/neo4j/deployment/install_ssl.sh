#!/bin/bash
# Run the installed copy as root on the dedicated host with port 80 free.
set -euo pipefail
domain=neo4j.het.io
hook=/usr/local/lib/hetionet/sync-neo4j-ssl.sh
test -x "$hook"
for legacy in pre/stop-neo4j.sh deploy/sync-neo4j-ssl.sh post/start-neo4j.sh; do
    if [[ -e "/etc/letsencrypt/renewal-hooks/$legacy" ]]; then
        echo "Review and retire the previous renewal hooks first (see deployment/README.md)." >&2
        exit 1
    fi
done
certbot certonly --standalone --agree-tos --noninteractive \
    --email team@greenelab.com --no-eff-email --domain "$domain" \
    --cert-name "$domain" --deploy-hook "$hook"
# Certbot skips deploy hooks when the existing certificate is still current.
"$hook"
