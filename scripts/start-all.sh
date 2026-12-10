#!/usr/bin/env bash
# Démarre toute la plateforme dans le bon ordre : réseau, images, coeur (mode on|off), RAN, app-urllc, test d'enregistrement.
# usage : ./scripts/start-all.sh [on|off]      (défaut : on)
set -euo pipefail
cd "$(dirname "$0")/.."
MODE="${1:-on}"
[[ "$MODE" == on || "$MODE" == off ]] || { echo "usage: $0 on|off"; exit 2; }

sudo modprobe sctp 2>/dev/null || true
chmod +x core/scripts/*.sh ran/*.sh app-urllc/*.sh app-urllc/scripts/*.sh scripts/*.sh 2>/dev/null || true
./create-network.sh

echo "== Construction des images"
docker build -q -t hopital5g-core:test core/ || docker image inspect hopital5g-core:test >/dev/null
docker compose -f ran/docker-compose.yml --env-file .env build || docker image inspect hopital5g-ran:test >/dev/null
docker compose -f app-urllc/docker-compose.yml --env-file .env build || docker image inspect hopital5g-urllc:test >/dev/null

echo "== Coeur (mode $MODE)"
docker compose -f core/docker-compose.yml --env-file .env up -d mongo
for _ in $(seq 1 60); do
  docker exec mongo mongosh --quiet --eval 'db.runCommand({ping:1}).ok' >/dev/null 2>&1 && break
  sleep 1
done
./core/scripts/switch-mode.sh "$MODE"
for _ in $(seq 1 90); do
  docker logs core 2>&1 | grep -q "All nine" && break
  sleep 2
done
docker logs core 2>&1 | grep -q "All nine" || { echo "KO : le coeur n'a pas démarré"; docker logs --tail 20 core; exit 1; }
sleep 5

echo "== RAN et app-urllc"
docker compose -f ran/docker-compose.yml --env-file .env up -d
docker compose -f app-urllc/docker-compose.yml --env-file .env up -d
./scripts/launch-ues.sh 10
docker exec ran stop_ues.sh >/dev/null 2>&1 || true
echo "OK plateforme prête (mode $MODE). Lancer des UE : ./scripts/launch-ues.sh <N>"
