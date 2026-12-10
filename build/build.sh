#!/bin/bash
# One-shot build of Android 1.0 for the SM-T113NU, ending in a TWRP-flashable zip.
#
# Needs: Linux (or WSL2) with Docker, ~15 GB free disk, 4+ GB RAM, internet.
# usage:  build/build.sh [WORK_DIR]        (default WORK_DIR: ./work)
# result: WORK_DIR/out/Android-1.0-SM-T113NU-<date>.zip
set -euo pipefail
KIT=$(cd "$(dirname "$0")/.." && pwd)
WORK=$(mkdir -p "${1:-$KIT/work}" && cd "${1:-$KIT/work}" && pwd)
SRC="$WORK/src"
OUT="$WORK/out"
JOBS=${JOBS:-$(nproc)}
mkdir -p "$SRC" "$OUT"

echo "==> [1/4] syncing AOSP 1.0 source into $SRC"
docker run --rm -v "$SRC:/src" -v "$KIT:/kit:ro" -e HOME=/tmp ubuntu:24.04 \
    sh -c 'apt-get -qq update && DEBIAN_FRONTEND=noninteractive apt-get -qq install -y git python3 patch ca-certificates >/dev/null && \
           git config --global --add safe.directory "*" && \
           python3 /kit/build/sync.py /src -j 6 && \
           bash /kit/build/prepare.sh /src && \
           chown -R '"$(id -u):$(id -g)"' /src'

echo "==> [2/4] building the Ubuntu 12.04 build container"
docker build -t aosp10-builder "$KIT/build"

echo "==> [3/4] make otapackage (this takes a while)"
docker run --rm -v "$SRC:/src" -u "$(id -u):$(id -g)" -e HOME=/tmp aosp10-builder \
    bash -c "cd /src && make CC=gcc-4.4 CXX=g++-4.4 -j$JOBS otapackage"

echo "==> [4/4] packaging the flashable zip"
docker run --rm -v "$SRC:/src:ro" -v "$KIT:/kit:ro" -v "$OUT:/out" -u "$(id -u):$(id -g)" \
    python:3.12-slim python3 /kit/tools/package.py \
        --product-out /src/out/target/product/t113nu \
        --kit /kit --out "/out/Android-1.0-SM-T113NU-$(date +%Y%m%d).zip"

echo "done: $(ls -1 "$OUT"/*.zip | tail -1)"
