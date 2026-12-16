#!/usr/bin/env bash
# Create the neo4j container used to load and query the Web Graph dumps.
# Usage: [CONAME=web-graph-neo4j] bash create.sh
set -eu

CONAME="${CONAME:-web-graph-neo4j}"

mkdir -p data/neo4j_db data/import data/export logs plugins

# Ports are published on localhost only: neo4j is not reachable from other machines.
docker run -d \
 --name "$CONAME" \
 -p 127.0.0.1:7474:7474 -p 127.0.0.1:7687:7687 \
 -v "$(pwd)/data/neo4j_db":/data \
 -v "$(pwd)/data/import":/import \
 -v "$(pwd)/data/export":/export \
 -v "$(pwd)/logs":/logs \
 -v "$(pwd)/plugins":/plugins \
 neo4j:2025.11.2 \
 sleep infinity
