# syntax=docker/dockerfile:1.6
# Fetch the two historical inputs at build time. Use a separate build stage
# so installing bzip2 does not rely on the legacy runtime's apt repositories.
FROM debian:bookworm-slim@sha256:e67eeead736ff7bbe258ef088bff683635c561b1fcfefad0806c1df4ab49ce0e AS archives
RUN apt-get update && apt-get install -y --no-install-recommends bzip2 gzip
ADD --checksum=sha256:0ad52672fc5c2e299803cdaf58110c6b10f9957d33f36b19f92d94d2480476fe https://raw.githubusercontent.com/hetio/hetionet/e319b1b50639b845a35e31fbc16afcbe9b8c2dfd/hetnet/neo4j/hetionet-v1.0.db.tar.bz2 /graph.tar.bz2
ADD --checksum=sha256:9932900015c5b8e7ec11f695d4f0fa2b8921d4b73e47ffd06811301f4225bed1 https://media.githubusercontent.com/media/dhimmel/het.io-rep-guides/4837f3dcdcdb56b14fdc2b998c8571ae7aad6b36/guides.tar.bz2 /guides.tar.bz2
SHELL ["/bin/bash", "-o", "pipefail", "-c"]
RUN mkdir /archives && \
    bzip2 -dc /graph.tar.bz2 | gzip -1 > /archives/graph.tar.gz && \
    bzip2 -dc /guides.tar.bz2 | gzip -1 > /archives/guides.tar.gz

# Keep the existing graph store and Browser extension compatible. The
# unsupported Neo4j release needs a separate, tested store migration.
FROM neo4j:3.5.12@sha256:ff1f1364852345645066b0596df686c6b394dd1b8046573e76cbbde4e4de8ed5
COPY --from=archives /archives /archives
COPY scripts /
COPY files/neo4j.conf /var/lib/neo4j/conf/
COPY files/neo4j-guide-extension-3.2.3.jar /var/lib/neo4j/plugins/
COPY guides /guides
RUN chmod 755 /get_data_run_neo4j.sh && \
    echo '263c7eda38c09893690dd2adf5f070d96349b6e08e14ce5071cd950615f6ec00  /var/lib/neo4j/plugins/neo4j-guide-extension-3.2.3.jar' | sha256sum -c - && \
    command -v gzip && command -v tar

# Anonymous, read-only access to the public graph is intentional.
ENV NEO4J_AUTH=none
WORKDIR /var/lib/neo4j
CMD ["/get_data_run_neo4j.sh"]
