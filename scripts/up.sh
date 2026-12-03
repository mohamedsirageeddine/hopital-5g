#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
./create-network.sh
[ -x monitoring/render.sh ] && ./monitoring/render.sh compose
docker compose up -d "$@"
docker compose ps
