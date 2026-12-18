#!/bin/sh
set -eu
if [ "${HETIONET_REQUIRE_TLS:-0}" = 1 ]; then
    for file in /ssl/neo4j.key /ssl/neo4j.cert; do
        if [ ! -s "$file" ] || [ ! -r "$file" ]; then
            echo "Expected readable production TLS material in /ssl." >&2
            exit 1
        fi
    done
fi
if [ "${1:-}" = --bootstrap ]; then
    sh /get_data.sh
fi
if [ ! -s /data/databases/graph.db/neostore ] || [ ! -s /data/guides/hetionet.html ]; then
    echo "Expected the prepared Hetionet graph and guides in /data. See docker/README.md." >&2
    exit 1
fi
exec /docker-entrypoint.sh neo4j
