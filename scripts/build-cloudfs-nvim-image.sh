#!/usr/bin/env bash
set -euo pipefail

BASE_IMAGE="${1:-192.168.49.250:5000/cloudfs-builder:0.2.10}"
TARGET_IMAGE="${2:-cloudfs-nvim:0.2.10}"

docker build -t "${TARGET_IMAGE}" - <<EOF
FROM ${BASE_IMAGE}
RUN apt-get update && apt-get install -y --no-install-recommends clangd-19 && rm -rf /var/lib/apt/lists/*
EOF
