#!/bin/bash
# Offline checks only. Never run Docker or touch a host data directory.
set -euo pipefail
cd "$(dirname "$0")/.."
for script in deployment/*.sh; do bash -n "$script"; done
for script in docker/scripts/*.sh; do sh -n "$script"; done
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$work/bin" "$work/data" "$work/archives" "$work/graph.db" "$work/site" "$work/guides/DB01156"
printf 'graph\n' > "$work/graph.db/neostore"
printf 'guide\n' > "$work/site/hetionet.html"
printf 'rep\n' > "$work/guides/DB01156/DOID_0050742.html"
tar -czf "$work/archives/graph.tar.gz" -C "$work" graph.db
bootstrap() {
    sh docker/scripts/get_data.sh "$work/data" "$work/archives" "$work/site"
}
# A failed second extraction must not publish the first.
printf 'missing\n' > "$work/archives/guides.tar.gz"
if bootstrap 2>/dev/null; then exit 1; fi
test ! -e "$work/data/databases/graph.db"
test ! -e "$work/data/guides"
tar -czf "$work/archives/guides.tar.gz" -C "$work" guides
bootstrap
cmp "$work/graph.db/neostore" "$work/data/databases/graph.db/neostore"
cmp "$work/guides/DB01156/DOID_0050742.html" "$work/data/guides/rep/DB01156/DOID_0050742.html"
printf 'existing store\n' > "$work/data/databases/graph.db/neostore"
if bootstrap 2>/dev/null; then exit 1; fi
grep -qx 'existing store' "$work/data/databases/graph.db/neostore"

# A prepared graph can serve Bolt even without the optional Browser guide.
sed -e "s|/data/|$work/data/|g" -e 's|exec /docker-entrypoint.sh neo4j|echo started|' \
    docker/scripts/get_data_run_neo4j.sh > "$work/start.sh"
mv "$work/data/guides" "$work/saved-guides"
HETIONET_REQUIRE_TLS=0 sh "$work/start.sh" 2>"$work/warnings" | grep -qx started
grep -q 'guide is missing' "$work/warnings"
mv "$work/data/databases" "$work/saved-databases"
if HETIONET_REQUIRE_TLS=0 sh "$work/start.sh" 2>/dev/null; then exit 1; fi

export PATH="$work/bin:$PATH" CALLS="$work/docker.log"
cat > "$work/bin/docker" <<'MOCK'
#!/bin/sh
printf '%s\n' "$@" >> "$CALLS"
if [ "$1" = ps ]; then printf '%s' "${RUNNING_ID:-}"; fi
exit "${DOCKER_EXIT:-0}"
MOCK
chmod +x "$work/bin/docker"
test "$(command -v docker)" = "$work/bin/docker"
image="registry.example.org/test@sha256:$(printf '%064d' 1)"
for script in deployment/run-docker.sh deployment/update-docker.sh; do
    if bash "$script" 'test:latest' 2>/dev/null; then exit 1; fi
    if bash "$script" 'test@sha256:1234' 2>/dev/null; then exit 1; fi
done
test ! -e "$CALLS"
if DOCKER_EXIT=1 bash deployment/update-docker.sh "$image"; then exit 1; fi
printf 'pull\n%s\n' "$image" | cmp - "$CALLS"
: > "$CALLS"
bash deployment/run-docker.sh "$image"
grep -Fxq -- '--pull=never' "$CALLS"
grep -Fxq -- '--publish=443:7473' "$CALLS"
grep -Fxq -- '--publish=7687:7687' "$CALLS"
if grep -q '7474' "$CALLS"; then exit 1; fi
grep -Fxq -- '--mount=type=bind,source=/etc/hetionet/tls,target=/ssl,readonly' "$CALLS"
grep -Fxq "$image" "$CALLS"

# Run a copy of the renewal hook with private temp paths and no ownership
# changes. Generate throwaway test material. Docker is still mocked.
mkdir "$work/lineage"
generate_pair() {
    openssl req -x509 -nodes -newkey rsa:2048 -days 1 -subj /CN=test.invalid \
        -keyout "$work/lineage/privkey.pem" -out "$work/lineage/fullchain.pem" 2>/dev/null
}
generate_pair
# Expand $work in the test hook at execution time.
# shellcheck disable=SC2016
sed -e 's|/etc/letsencrypt/live/neo4j.het.io|"$work/lineage"|g' \
    -e 's|/etc/hetionet|"$work/host"|g' \
    -e 's/-o root -g 101 //g' -e 's/-o root -g root //g' \
    deployment/sync-neo4j-ssl.sh > "$work/hook.sh"
if grep -qF /etc/ "$work/hook.sh"; then exit 1; fi
export work
: > "$CALLS"
RENEWED_LINEAGE=unrelated bash "$work/hook.sh"
test ! -e "$work/host"
RENEWED_LINEAGE="$work/lineage" RUNNING_ID='' bash "$work/hook.sh"
openssl pkcs8 -nocrypt -in "$work/host/tls/neo4j.key" -out /dev/null
test "$(find "$work/host/tls" -name neo4j.key -perm 0440)" = "$work/host/tls/neo4j.key"
if grep -Fxq restart "$CALLS"; then exit 1; fi
: > "$CALLS"
RENEWED_LINEAGE="$work/lineage" RUNNING_ID=fixture bash "$work/hook.sh"
test ! -s "$CALLS"
generate_pair
cp "$work/lineage/privkey.pem" "$work/new.pem"
cp "$work/host/tls/neo4j.key" "$work/lineage/privkey.pem"
if RENEWED_LINEAGE="$work/lineage" RUNNING_ID=fixture bash "$work/hook.sh" 2>/dev/null; then exit 1; fi
test ! -s "$CALLS"
cp "$work/new.pem" "$work/lineage/privkey.pem"
RENEWED_LINEAGE="$work/lineage" RUNNING_ID=fixture bash "$work/hook.sh"
grep -Fxq restart "$CALLS"
grep -Fxq fixture "$CALLS"

for setting in dbms.read_only=true dbms.transaction.timeout=120s dbms.allow_upgrade=false dbms.logs.query.enabled=false \
    dbms.logs.query.parameter_logging_enabled=false dbms.security.allow_csv_import_from_file_urls=false \
    browser.remote_content_hostname_whitelist=neo4j.het.io; do
    grep -Fxq "$setting" docker/files/neo4j.conf
done
echo "Offline bootstrap, deployment and configuration checks passed."
