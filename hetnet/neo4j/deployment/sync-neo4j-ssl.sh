#!/bin/bash
# Certbot deploy hook, installed as root. Only service this one lineage.
set -euo pipefail
umask 077
source_dir=/etc/letsencrypt/live/neo4j.het.io
[[ ${RENEWED_LINEAGE:-$source_dir} == "$source_dir" ]] || exit 0
dest=/etc/hetionet/tls
# Restrict traversal on the host. GID 101 is neo4j in the pinned image.
install -d -o root -g root -m 0700 /etc/hetionet
install -d -o root -g 101 -m 0750 "$dest"
stage=$(mktemp -d "$dest/.renew.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
# Neo4j 3.5 expects an unencrypted PKCS#8 key. Reject mismatched pairs
# before changing the mounted files or restarting the service.
openssl pkcs8 -topk8 -nocrypt -in "$source_dir/privkey.pem" -out "$stage/private.pem"
openssl pkey -in "$stage/private.pem" -pubout -out "$stage/key.pub"
openssl x509 -in "$source_dir/fullchain.pem" -pubkey -noout > "$stage/cert.pub"
cmp -s "$stage/key.pub" "$stage/cert.pub" || {
    echo "Certificate and private key do not match." >&2
    exit 1
}
install -o root -g 101 -m 0440 "$stage/private.pem" "$stage/neo4j.key"
install -o root -g 101 -m 0440 "$source_dir/fullchain.pem" "$stage/neo4j.cert"
changed=false
for file in neo4j.key neo4j.cert; do
    if ! cmp -s "$stage/$file" "$dest/$file"; then
        changed=true
    fi
    mv -f "$stage/$file" "$dest/$file"
done
if [[ $changed == true ]]; then
    running=$(docker ps --quiet --filter 'name=^/hetionet-container$')
    if [[ -n $running ]]; then
        docker restart --time 120 "$running"
    fi
fi
