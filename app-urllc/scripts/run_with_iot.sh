#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."

SC="${1:?Scenario S2, S3 ou S4}"
MODE="${2:?Mode on ou off}"
N="${3:?Nombre UE mMTC}"

case "$SC:$MODE:$N" in
  S2:on:10|S2:on:50|S2:on:100|S2:on:200|S2:on:500) ;;
  S3:off:10|S3:off:50|S3:off:100|S3:off:200|S3:off:500) ;;
  S4:on:500|S4:off:500) ;;
  *) echo "KO : scenario ou palier invalide"; exit 1 ;;
esac

CURRENT=$(grep '^SLICING_MODE=' .env | cut -d= -f2)

if [ "$CURRENT" != "$MODE" ]; then
    echo "KO : mode slicing incorrect"
    exit 1
fi

OUT="results/urllc/${SC}_${MODE}_${N}.csv"

if [ -e "$OUT" ]; then
    echo "KO : le CSV existe deja : $OUT"
    exit 1
fi

DIR="$HOME/diagnostic-iot/${SC}-${MODE}-${N}-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$DIR"

echo "===== $SC $MODE $N UE ====="

if [ "${KEEP_UES:-0}" = "1" ]; then
    echo "Conservation des UE existants" | tee "$DIR/enregistrement.log"
else
    ./scripts/launch-ues.sh "$N" | tee "$DIR/enregistrement.log"
fi

docker exec ran list_ues.sh > "$DIR/ue-avant.csv"

M=$(grep -c ',mmtc$' "$DIR/ue-avant.csv" || true)
U=$(grep -c ',urllc$' "$DIR/ue-avant.csv" || true)

if [ "$M" -ne "$N" ] || [ "$U" -ne 5 ]; then
    echo "KO : nombre UE incorrect"
    exit 1
fi

GNB=$(docker exec ran pgrep -x nr-gnb)

PERIOD=1
if [ "$SC" = S4 ]; then
    PERIOD=0.05
fi

docker kill -s USR2 app-iot >/dev/null

echo "Debut IoT : $(date -Iseconds)" | tee "$DIR/chronologie.log"

docker exec \
    -e IOT_PERIOD_S="$PERIOD" \
    -e IOT_FAKE_UES=0 \
    ran python3 /scripts/iot/gen_iot.py 330 \
    > "$DIR/iot.log" 2>&1 &

GP=$!

sleep 3
kill -0 "$GP"

echo "Debut URLLC : $(date -Iseconds)" | tee -a "$DIR/chronologie.log"

docker exec ran \
    /scripts/urllc/run_urllc.sh "$SC" "$MODE" "$N" 5 \
    2>&1 | tee "$DIR/urllc.log" &

UP=$!

while kill -0 "$UP" 2>/dev/null; do
    date -Iseconds >> "$DIR/ressources.log"

    docker stats --no-stream \
        >> "$DIR/ressources.log"

    docker exec ran pgrep -a nr-gnb \
        >> "$DIR/ressources.log" || true

    sleep 10
done

wait "$UP"

echo "Fin URLLC : $(date -Iseconds)" | tee -a "$DIR/chronologie.log"

kill -0 "$GP" || {
    echo "ATTENTION : IoT termine avant le controle final"
}

wait "$GP"

sleep 2

docker kill -s USR1 app-iot >/dev/null
sleep 1

docker exec app-iot cat /tmp/iot_stats.json \
    > "$DIR/iot_stats.json"

echo "Fin IoT : $(date -Iseconds)" | tee -a "$DIR/chronologie.log"

docker exec ran list_ues.sh > "$DIR/ue-apres.csv"

GNB_AFTER=$(docker exec ran pgrep -x nr-gnb || true)

cp "$OUT" "$DIR/"

cat "$DIR/urllc.log"
cat "$DIR/iot.log"
cat "$DIR/iot_stats.json"
echo

if [ "$GNB" != "$GNB_AFTER" ]; then
    echo "ATTENTION : gNB arrete ou redemarre"
fi

echo "Resultats sauvegardes dans : $DIR"
