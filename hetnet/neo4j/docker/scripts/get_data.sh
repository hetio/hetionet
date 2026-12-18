#!/bin/sh
# Only used for the explicit, isolated bootstrap of a fresh volume. Tests
# supply local fixture directories instead of the container mount points.
set -eu
umask 027
archives=${2:-/archives}
guides=${3:-/guides}
cd "${1:-/data}"
for target in databases/graph.db guides; do
    if [ -e "$target" ] || [ -L "$target" ]; then
        echo "Bootstrap requires an empty volume." >&2
        exit 1
    fi
done
stage=$(mktemp -d ./.hetionet.XXXXXXXX)
trap 'rm -rf -- "$stage"' EXIT

tar -xzf "$archives/graph.tar.gz" -C "$stage"
cp -R "$guides" "$stage/guides"
mkdir "$stage/guides/rep"
tar -xzf "$archives/guides.tar.gz" --strip-components=1 -C "$stage/guides/rep"
test -s "$stage/graph.db/neostore"
test -s "$stage/guides/hetionet.html"
test -s "$stage/guides/rep/DB01156/DOID_0050742.html"
mkdir -p databases
mv "$stage/graph.db" databases/
mv "$stage/guides" ./
