#!/usr/bin/env bash
# Lance N UE mMTC (+ 5 URLLC) de façon fiable : arrêt propre, pause, gNB relancé s'il est né avant l'AMF.
# usage : ./scripts/launch-ues.sh <N_mmtc>      ex : ./scripts/launch-ues.sh 100
set -euo pipefail
cd "$(dirname "$0")/.."
N="${1:?usage: $0 <N_mmtc>}"
docker exec ran stop_ues.sh >/dev/null 2>&1 || true
sleep 5
# Si le coeur n'a jamais accepté de gNB depuis son démarrage, le gNB actuel est périmé : on le relance.
if ! docker logs --since "$(docker inspect -f "{{.State.StartedAt}}" core)" core 2>&1 | grep -q "gNB-N2 accepted"; then
  docker exec ran pkill -x nr-gnb 2>/dev/null || true
  sleep 2
fi
res=$(docker exec ran launch_ues.sh "$N" | tail -n 1)
echo "$res"
want=$(echo "$res" | sed -E 's/.*voulus=([0-9]+).*/\1/')
got=$(echo "$res" | sed -E 's/.*enregistres=([0-9]+).*/\1/')
[ -n "$want" ] && [ "$want" = "$got" ] || { echo "KO enregistrement $got/$want"; exit 1; }
echo "OK enregistrement $got/$want"
