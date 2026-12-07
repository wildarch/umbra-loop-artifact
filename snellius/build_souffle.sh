#!/bin/bash
set -e

# 1. Build the image (compiles Souffle and the Datalog programs)
docker build -f snellius/souffle.Dockerfile -t umbra-loop-souffle datalog/perf/

# 2. Create a docker container (without starting it)
CONTAINER_ID=$(docker create umbra-loop-souffle)

# 3. Export the container's filesystem to a tar.gz file
docker export "$CONTAINER_ID" | gzip > ./snellius/souffle.tar.gz

# 4. Remove the container
docker rm "$CONTAINER_ID"
