#!/usr/bin/env bash
# usage (depuis la racine, sur l hote) : app-iot/scripts/run_mmtc.sh <S2|S3|S4> <n_mmtc> [on|off]
# variables : RUNS (defaut 5), WINDOW (defaut 60 s, minimum 20), MMTC_ONLY=1 (sans mesures URLLC)
set -euo pipefail
cd "$(dirname "$0")/../.."
R_IN="${RUNS:-}"; W_IN="${WINDOW:-}"; ONLY_IN="${MMTC_ONLY:-0}"
set -a; source .env; set +a
SC="${1:?S2, S3 ou S4}"; N="${2:?nombre de UE mMTC}"
RUNS="${R_IN:-5}"; WINDOW="${W_IN:-60}"; ONLY="$ONLY_IN"
case "$SC" in
  S2) MODE=on;;
  S3) MODE=off;;
  S4) MODE="${3:?S4 demande on ou off}";;
  *) echo "scenario inconnu : $SC"; exit 1;;
esac
[ "$MODE" = on ] || [ "$MODE" = off ] || { echo "mode inconnu : $MODE"; exit 1; }
cur=$(grep '^SLICING_MODE=' .env | cut -d= -f2 || true)
[ "$cur" = "$MODE" ] || { echo "KO : la plateforme est en mode $cur, il faut $MODE"; exit 1; }
OUT="results/mmtc/${SC}_${MODE}_${N}.csv"

if [ -e "$OUT" ]; then
  echo "KO : $OUT existe deja. Supprime-le : sudo rm -f $OUT"; exit 1
fi
if [ "$ONLY" != 1 ] && [ -e "results/urllc/${SC}_${MODE}_${N}.csv" ]; then
  echo "KO : le CSV URLLC existe deja (membre 4). Utilise MMTC_ONLY=1 pour mesurer seulement le mMTC."; exit 1
fi

res() {  # somme RAM (Mo) et CPU (%) des conteneurs actifs
  local names; names=$(docker ps --format '{{.Names}}' | grep -xE 'core|upf1|upf2|ran|app-iot' | tr '\n' ' ')
  docker stats --no-stream --format '{{.CPUPerc}},{{.MemUsage}}' $names | awk -F, '
    { gsub("%","",$1); cpu+=$1; split($2,a," / "); v=a[1];
      if (v ~ /GiB/) { sub("GiB","",v); v*=1024 } else if (v ~ /MiB/) { sub("MiB","",v) }
      else if (v ~ /KiB/) { sub("KiB","",v); v/=1024 } else { sub("B","",v); v/=1048576 }
      ram+=v }
    END { printf "%.1f,%.1f\n", ram, cpu }'
}

echo "== $SC ($MODE) palier $N : lancement des UE (MMTC_ONLY=$ONLY)"
if [ "${KEEP_UES:-0}" = 1 ]; then
  out="UE conserves duree_s=0"
else
  LAUNCH=./scripts/launch-ues.sh
  if [ "$N" -gt 100 ]; then LAUNCH=./scripts/launch-ues-progressive.sh; fi
  out=$("$LAUNCH" "$N") || { echo "$out"; echo "KO : tous les UE ne se sont pas enregistres"; exit 1; }
fi
duree=$(echo "$out" | sed -nE 's/.*duree_s=([0-9]+).*/\1/p' | head -n1)
duree=${duree:-0}
reg=$(docker exec ran list_ues.sh | grep -c ',mmtc$' || true)
taux=$(awk -v r="$reg" -v n="$N" 'BEGIN{printf "%.1f\n", r/n*100}')

ENVOPT=()
[ "$SC" = S4 ] && ENVOPT=(-e "IOT_PERIOD_S=${IOT_SAT_PERIOD_S:-0.05}")

UPID=""
LOG="/tmp/run_urllc_${SC}_${MODE}_${N}.log"
if [ "$ONLY" != 1 ]; then
  docker exec ran bash /scripts/urllc/run_urllc.sh "$SC" "$MODE" "$N" "$RUNS" > "$LOG" 2>&1 &
  UPID=$!
  sleep 3
  kill -0 "$UPID" 2>/dev/null || { echo "KO : run_urllc.sh est arrete :"; cat "$LOG"; exit 1; }
fi

echo "scenario,slicing,n_ue,run,timestamp,enregistres,taux_reussite_pct,temps_enreg_s,debit_agrege_mbps,perte_pct,ram_mo,cpu_pct" > "$OUT"
GL="/tmp/gen_${SC}_${MODE}_${N}.out"
for r in $(seq 1 "$RUNS"); do
  docker kill -s USR2 app-iot >/dev/null
  docker exec "${ENVOPT[@]}" ran python3 /scripts/iot/gen_iot.py "$WINDOW" > "$GL" 2>&1 &
  GP=$!
  sleep $((WINDOW-8))
  ressrc=$(res)
  wait "$GP" || { echo "KO : gen_iot.py a echoue :"; cat "$GL"; exit 1; }
  sleep 2
  docker kill -s USR1 app-iot >/dev/null; sleep 1
  sent=$(sed -nE 's/.*SENT=([0-9]+).*/\1/p' "$GL" | tail -n1)
  [ -n "$sent" ] || { echo "KO : SENT introuvable :"; cat "$GL"; exit 1; }
  stats=$(docker exec app-iot python3 -c "import json;d=json.load(open('/tmp/iot_stats.json'));print(sum(d['recv'].values()),d['bytes'])")
  recv=${stats% *}; bytes=${stats#* }
  calc=$(awk -v s="$sent" -v rx="$recv" -v b="$bytes" -v w="$WINDOW" 'BEGIN{p=(s>0)?(s-rx)/s*100:100; if(p<0)p=0; printf "%.3f %.3f\n", b*8/w/1e6, p}')
  debit=${calc% *}; perte=${calc#* }
  echo "$SC,$MODE,$N,$r,$(date -Iseconds),$reg,$taux,$duree,$debit,$perte,$ressrc" >> "$OUT"
  printf 'mmtc_registered_ue{scenario="%s",slicing="%s"} %s\nmmtc_throughput_mbps{scenario="%s",slicing="%s"} %s\nmmtc_loss_percent{scenario="%s",slicing="%s"} %s\n' \
    "$SC" "$MODE" "$reg" "$SC" "$MODE" "$debit" "$SC" "$MODE" "$perte" > results/prom/mmtc.prom.tmp
  mv results/prom/mmtc.prom.tmp results/prom/mmtc.prom
  echo "fenetre $r/$RUNS : envoyes=$sent recus=$recv perte=${perte}% debit=${debit} Mb/s"
  if [ -z "$(docker exec ran pgrep -x nr-gnb || true)" ]; then
    echo "ATTENTION : le gNB s est arrete pendant la fenetre $r. Mesure interrompue."
    docker exec ran pkill -f run_urllc.sh || true
    exit 1
  fi
done

if [ -n "$UPID" ]; then
  if ! wait "$UPID"; then echo "ATTENTION : run_urllc a echoue :"; tail -n 5 "$LOG"; fi
fi
docker exec ran stop_ues.sh >/dev/null 2>&1 || true
echo "OK palier $N termine : $OUT"
[ -n "$UPID" ] && tail -n 3 "$LOG"
exit 0
