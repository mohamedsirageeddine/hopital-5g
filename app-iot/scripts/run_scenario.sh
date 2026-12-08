#!/usr/bin/env bash
# usage : app-iot/scripts/run_scenario.sh <S2|S3|S4> [on|off]    (le mode est obligatoire pour S4)
# variables : ONLY="10 50" (paliers choisis), MMTC_ONLY=1 (sans mesures URLLC)
set -euo pipefail
cd "$(dirname "$0")/../.."
SC="${1:?S2, S3 ou S4}"
case "$SC" in
  S2) MODE=on;  DEF="10 50 100 200 500";;
  S3) MODE=off; DEF="10 50 100 200 500";;
  S4) MODE="${2:?S4 demande on ou off}"; DEF="500";;
  *) echo "scenario inconnu : $SC"; exit 1;;
esac
[ "$MODE" = on ] || [ "$MODE" = off ] || { echo "mode inconnu : $MODE"; exit 1; }
PALIERS="${ONLY:-$DEF}"
cur=$(grep '^SLICING_MODE=' .env | cut -d= -f2 || true)
if [ "$cur" != "$MODE" ]; then
  echo "== passage en mode $MODE"
  ./core/scripts/switch-mode.sh "$MODE"
  for _ in $(seq 1 90); do docker logs core 2>&1 | grep -q "All nine" && break; sleep 2; done
  sleep 5
fi
for n in $PALIERS; do ./app-iot/scripts/run_mmtc.sh "$SC" "$n" "$MODE"; done
