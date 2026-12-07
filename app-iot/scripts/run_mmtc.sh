#!/usr/bin/env bash
# usage (depuis la racine, sur l hote) : app-iot/scripts/run_mmtc.sh <S2|S3|S4> <n_mmtc>
# variables : RUNS (defaut 5), WINDOW (defaut 60 s)
set -euo pipefail
cd "$(dirname "$0")/../.."
R_IN="${RUNS:-}"; W_IN="${WINDOW:-}"
set -a; source .env; set +a
SC="${1:?S2, S3 ou S4}"; N="${2:?nombre de UE mMTC}"
RUNS="${R_IN:-5}"; WINDOW="${W_IN:-60}"
case "$SC" in S2) MODE=on;; S3|S4) MODE=off;; *) echo "scenario inconnu : $SC"; exit 1;; esac
OUT="results/mmtc/${SC}_${MODE}_${N}.csv"

if [ -e "$OUT" ] || [ -e "results/urllc/${SC}_${MODE}_${N}.csv" ]; then
  echo "KO : un CSV existe deja pour $SC $N. Supprime-le : sudo rm -f results/*/${SC}_${MODE}_${N}.csv"; exit 1
fi

res() {  # somme RAM (Mo) et CPU (%) des conteneurs actifs
  local names; names=$(docker ps --format '{{.Names}}' | grep -xE 'core|upf1|upf2|ran|app-iot' | tr '\n' ' ')
  docker stats --no-stream --format '{{.CPUPerc}},{{.MemUsage}}' $names | awk -F, '
    { gsub("%","",$1); cpu+=$1; split($2,a," / "); v=a[1];
      if (v ~ /GiB/) { sub("GiB","",v); v*=1024 } else if (v ~ /MiB/) { sub("MiB","",v) }
      else if (v ~ /KiB/) { sub("KiB","",v); v/=1024 } else { sub("B","",v); v/=1048576 }
      ram+=v }
    END { printf "%.1f,%.1f", ram, cpu }'
}

snap() {  # affiche : recus octets duree envoyes (meme ordre a chaque appel)
  docker kill -s USR1 app-iot >/dev/null; sleep 1
  local st se
  st=$(docker exec app-iot python3 -c "import json;d=json.load(open('/tmp/iot_stats.json'));print(sum(d['recv'].values()),d['bytes'],d['duration'])")
  se=$(docker exec ran cat /tmp/iot_sent)
  echo "$st $se"
}

echo "== $SC ($MODE) palier $N : lancement des UE"
out=$(./scripts/launch-ues.sh "$N") || { echo "$out"; echo "KO : tous les UE ne se sont pas enregistres"; exit 1; }
duree=$(echo "$out" | sed -nE 's/.*duree_s=([0-9]+).*/\1/p' | head -n1)
reg=$(docker exec ran list_ues.sh | grep -c ',mmtc$' || true)
taux=$(awk -v r="$reg" -v n="$N" 'BEGIN{printf "%.1f\n", r/n*100}')

ENVOPT=()
[ "$SC" = S4 ] && ENVOPT=(-e "IOT_PERIOD_S=${IOT_SAT_PERIOD_S:-0.05}")
docker exec ran rm -f /tmp/iot_sent
docker kill -s USR2 app-iot >/dev/null
docker exec -d "${ENVOPT[@]}" ran python3 /scripts/iot/gen_iot.py $((RUNS*WINDOW+30))
sleep 3

LOG="/tmp/run_urllc_${SC}_${N}.log"
docker exec ran bash /scripts/urllc/run_urllc.sh "$SC" "$MODE" "$N" "$RUNS" > "$LOG" 2>&1 &
UPID=$!
sleep 5
kill -0 "$UPID" 2>/dev/null || { echo "KO : run_urllc.sh est arrete :"; cat "$LOG"; docker exec ran pkill -f gen_iot.py || true; exit 1; }

echo "scenario,slicing,n_ue,run,timestamp,enregistres,taux_reussite_pct,temps_enreg_s,debit_agrege_mbps,perte_pct,ram_mo,cpu_pct" > "$OUT"
read -r r0 b0 d0 s0 < <(snap)
for r in $(seq 1 "$RUNS"); do
  sleep "$WINDOW"
  read -r r1 b1 d1 s1 < <(snap)
  read -r debit perte < <(awk -v s="$((s1-s0))" -v rx="$((r1-r0))" -v b="$((b1-b0))" -v d1="$d1" -v d0="$d0" \
    'BEGIN{t=d1-d0; p=(s>0)?(s-rx)/s*100:100; if(p<0)p=0; printf "%.3f %.3f\n", b*8/t/1e6, p}')
  echo "$SC,$MODE,$N,$r,$(date -Iseconds),$reg,$taux,$duree,$debit,$perte,$(res)" >> "$OUT"
  printf 'mmtc_registered_ue{scenario="%s",slicing="%s"} %s\nmmtc_throughput_mbps{scenario="%s",slicing="%s"} %s\nmmtc_loss_percent{scenario="%s",slicing="%s"} %s\n' \
    "$SC" "$MODE" "$reg" "$SC" "$MODE" "$debit" "$SC" "$MODE" "$perte" > results/prom/mmtc.prom.tmp
  mv results/prom/mmtc.prom.tmp results/prom/mmtc.prom
  echo "fenetre $r/$RUNS : envoyes=$((s1-s0)) recus=$((r1-r0)) perte=${perte}% debit=${debit} Mb/s"
  r0=$r1; b0=$b1; d0=$d1; s0=$s1
done

if ! wait "$UPID"; then echo "ATTENTION : run_urllc a echoue :"; tail -n 5 "$LOG"; fi
docker exec ran pkill -f gen_iot.py || true
docker exec ran stop_ues.sh >/dev/null 2>&1 || true
echo "OK palier $N termine : $OUT"
tail -n 3 "$LOG"
