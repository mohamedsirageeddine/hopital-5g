#!/usr/bin/env bash
# Démarre le monitoring (Prometheus, Grafana, cAdvisor, node-exporter, blackbox) sur la plateforme déjà démarrée.
# Prérequis : ./scripts/start-all.sh on|off. Grafana : tunnel SSH (voir monitoring/README.md).
set -euo pipefail
cd "$(dirname "$0")/.."
docker ps --format '{{.Names}}' | grep -qx core || { echo "KO : la plateforme n'est pas démarrée (./scripts/start-all.sh on)"; exit 1; }
./monitoring/render.sh
docker compose -f monitoring/docker-compose.yml --env-file .env up -d
sleep 20
./monitoring/selftest.sh
