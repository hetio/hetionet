# Neo4j Database format

`hetionet-v1.0.db.tar.bz2` is a bzip2-compressed tarball of a Neo4j database. The database has been migrated to the Neo4j 3.0.1 Community Edition.

`hetionet-v1.0-neo4j.dump` is a neo4j database dump [created with](https://github.com/hetio/hetionet/issues/43#issuecomment-1179821443) `neo4j-admin dump`.

## Nomenclature

The Neo4j graph uses slightly different names for metanodes (Neo4j labels) and metaedges (Neo4j relationship types).
See [`labels.tsv`](labels.tsv) for the node type mapping and [`types.tsv`](types.tsv) for the edge type mapping.
We conform to the Neo4j style of CamelCase labels and ALL_CAPS relationship types.
In addition, Neo4j relationship types are appended with metaedge standard abbreviations.
This adds source/target metanode awareness to relationship types and [enables](https://think-lab.github.io/d/112/#6 "Query Optimization · Using the neo4j graph database for hetnets · Thinklab Discussion in Project Rephetio") optimized queries.

## Running the public graph

Use the [local container guide](docker/README.md) for a fresh, isolated copy.
The [deployment guide](deployment/README.md) covers the public read-only
Browser and custom Hetionet guides. Use only the reviewed, checksum-verified
archive or a trusted snapshot matching the selected Neo4j version. Do not
disable TLS certificate verification or stream downloads into a live store.
