# Hetionet Browser image

This image preserves the existing Neo4j 3.5.12 Community Edition store and
guide extension. The engine is obsolete. Treat this as a compatibility build
and plan a separate supported-version migration before relying on it for
long-term public service. The anonymous, read-only profile is for this
public dataset only.

## Build

Use a recent Docker BuildKit with [Dockerfile 1.6 checksum
support](https://docs.docker.com/reference/dockerfile/#add---checksum).
From this directory on Linux x86-64, run these commands.

```sh
docker build --platform linux/amd64 -t hetionet:review .
bash ../tests/check.sh
```

The build downloads the original database and Rephetio guides at pinned
GitHub commits. Both archives are verified with SHA-256 before decompression.
The runtime starts without downloading code or data. Update pins only after
reviewing the source, archive layout and checksums. The guide extension
remains necessary for the custom guides.

## Running locally

Use a **new** volume. Budget space for the build, at least 6 GB of expanded
data and additional room for migration. Initialization can take several
minutes. The first command enables a one-time upgrade of the historical
archive inside an isolated container. No ports are published.

```sh
docker volume create hetionet-review
docker run --rm --network none --name hetionet-bootstrap \
  --volume hetionet-review:/data \
  --env NEO4J_dbms_allow__upgrade=true \
  hetionet:review /get_data_run_neo4j.sh --bootstrap
```

Wait for the server to finish starting. From another terminal, stop the
bootstrap container with `docker stop --time 120 hetionet-bootstrap`.
Then run the prepared store on loopback.

```sh
docker run --rm --name hetionet-review \
  --publish=127.0.0.1:7474:7474 --publish=127.0.0.1:7687:7687 \
  --volume hetionet-review:/data hetionet:review
```

Open the local Browser at <http://localhost:7474/>. Its startup guide and
stylesheet reference the public Hetionet site. Use a network-isolated test
environment for offline validation. On failure, review the logs and use a
new staging volume for another bootstrap. Never bootstrap over production
data. For deployment, see [the host checklist](../deployment/README.md).
