#!/usr/bin/env bash
# Cast of boot.sh: image with QEMU Calypso already built, then recording.
# Requirements: Docker. Outputs in $OUT/casts and $OUT/logs (default /opt/GSM/demos/demo1).
set -euo pipefail
. "$(cd "$(dirname "$0")/../.." && pwd)/need.sh"; need_docker
HERE=$(cd "$(dirname "$0")" && pwd); cd "$HERE"
TAG=calypso-cast:b2bace0
docker build --no-cache --pull -t "$TAG" .
OUT=${OUT:-$(dirname "$HERE")}   # the demo1 folder
mkdir -p "$OUT/casts" "$OUT/logs"
docker run --rm \
  -e IMAGE_TAG="$TAG" \
  -e IMAGE_ID="$(docker image inspect -f '{{.Id}}' "$TAG")" \
  -e BASE_DIGEST="$(docker image inspect -f '{{index .RepoDigests 0}}' ubuntu:24.04)" \
  -v "$OUT/casts:/root/casts" -v "$OUT/logs:/root/logs" \
  "$TAG"
