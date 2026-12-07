#!/bin/bash
set -e

IMAGE_TARBALL=./umbra-docker-e72a14d6d9.tar.gz
IMAGE_TAG=localhost/umbra-release:e72a14d6d9

# 1. Load the umbra docker image from the local tarball
docker load -i "$IMAGE_TARBALL"

# 2. Create an umbra docker container (without starting it)
CONTAINER_ID=$(docker create "$IMAGE_TAG")

# 3. Export the container's filesystem to a tar.gz file
docker export "$CONTAINER_ID" | gzip > ./snellius/umbra.tar.gz

# 4. Remove the container
docker rm "$CONTAINER_ID"
