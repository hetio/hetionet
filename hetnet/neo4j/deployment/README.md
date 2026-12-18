# Deploying the Hetionet Browser

These scripts target the dedicated Linux host for `neo4j.het.io`. This is
a staged change to the legacy read-only service. No scripts update the
host OS, install Docker or grant accounts additional privileges.

## Before cutover

1. Provision supported Ubuntu, Docker Engine, OpenSSL and Certbot with routine
   security updates. Use a designated Docker operator. Review any previous
   `/etc/cron.daily/upgrade-pkg` job and old scripts in `~/docker-scripts`.
   Retire superseded jobs and copies manually. Keep host patching enabled.
2. Record the running image digest and configuration. Make and test a
   consistent backup of the stopped volume, certificates and renewal
   settings. Use a separate copy for staging. The legacy image requires
   Linux amd64 and the matching store format. [Build and validate it](../docker/README.md)
   before publishing to an approved registry. Scan the complete image and
   review the unsupported engine and plugin separately.
3. Verify the existing host paths `/home/ubuntu/hetionet-data` and
   `/home/ubuntu/neo4j-logs`. The image expects the prepared graph under
   `databases/graph.db` and existing guides in `guides/`. Neo4j needs
   filesystem write access for locks even when queries are read-only.
   Confirm [UID and GID 101](https://github.com/hetio/hetionet/pull/26#issuecomment-547090526)
   in the approved image with `docker run --rm --network none --entrypoint id "$IMAGE" neo4j`. Account for any
   Docker user namespace remapping before installing certificates.
4. Stage the scripts with `./setup.sh`. From `/usr/local/lib/hetionet`, run
   `./update-docker.sh "$IMAGE"` with the reviewed registry reference
   including its full `@sha256` digest. This only pulls the image. Verify
   the same digest on the cutover host.
5. Review firewall rules for HTTPS on 443 and Bolt on 7687. Port 80 is
   reserved for Certbot HTTP-01 validation. The graph's plaintext HTTP
   port is no longer published. Migrate HTTP consumers to HTTPS first.
   The [3.5.12 entrypoint](https://github.com/neo4j/docker-neo4j-publish/blob/b4715971c153883225394b2c66d6c8ecf8a1bc93/3.5.12/community/docker-entrypoint.sh)
   exposes the same certificate files to both connectors. Bolt still
   permits plaintext for legacy clients. Restrict access where feasible.
   The proposed connectivity search client defaults to
   `bolt+s://neo4j.het.io:7687`. Test its CA chain, hostname and protocol
   negotiation separately on staging with a matching certificate. An HTTPS
   check does not exercise Bolt. Resolve any verification failures before
   rollout, keeping client verification enabled.
6. Enforce outbound restrictions on the container
   network including access to private services and cloud metadata.
   Read-only queries alone do not provide network isolation.

## TLS and rollout

- Check the domain, contact email and certificate lineage. During the
  maintenance window, retire the previous Certbot scripts
  `pre/stop-neo4j.sh`, `deploy/sync-neo4j-ssl.sh` and `post/start-neo4j.sh`
  from `/etc/letsencrypt/renewal-hooks/` after preserving rollback copies.
  Stop the previous container to release port 80. Keep that container
  under a different name for rollback. Never run two containers on the
  same graph directory.
- Run `sudo /usr/local/lib/hetionet/install_ssl.sh`. Verify Certbot saved
  the new deploy hook for this lineage, especially on previously issued
  certificates. Review any legacy key copies in `/home/ubuntu/ssl`,
  arrange key rotation and remove old copies securely after rollback is
  no longer needed. The new directory is mounted read-only with a
  group-readable key inside a host root-only parent.
- Run `./run-docker.sh "$IMAGE"` from the installed directory. Verify the
  actual digest, service UID, certificate chain, key restrictions,
  read-only database setting and query timeout. Test Browser startup,
  guides and styling, a fixed public graph query and connectivity search
  against staging first. Review logs for privacy. Confirm Certbot renewal
  succeeds, reloads the certificate and leaves a stopped service stopped.
- On failure, stop the candidate gracefully with `./stop-docker.sh`.
  Keep it separate while restoring the previous image, matching data,
  certificate configuration and renewal hooks. Test those paths again.
  Pinning the older release keeps this migration reversible. A supported
  Neo4j version still requires a separate store and client migration.
