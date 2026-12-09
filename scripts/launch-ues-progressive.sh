#!/usr/bin/env bash
# Enregistre N UE mMTC (+ 5 URLLC) PAR LOTS, avec un gNB neuf, pour éviter le plantage de nr-gnb à 400-500 UE.
# usage : ./scripts/launch-ues-progressive.sh <N_mmtc> [taille_lot=50]
# Ensuite, mesurer avec : KEEP_UES=1 ./app-urllc/scripts/run_with_iot.sh <S> <on|off> <N>
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; source .env; set +a
N="${1:?usage: $0 <N_mmtc> [taille_lot]}"; BATCH="${2:-50}"

docker exec ran stop_ues.sh >/dev/null 2>&1 || true
docker exec ran pkill -x nr-gnb 2>/dev/null || true
sleep 5
# gNB neuf + 5 UE URLLC (launch_ues.sh 0 démarre le gNB s'il est absent)
docker exec ran launch_ues.sh 0 | tail -n 1

count() { docker exec ran bash -c 'ip -o link | grep -c uesimtun' || true; }
done_n=0
while [ "$done_n" -lt "$N" ]; do
  n=$(( N - done_n < BATCH ? N - done_n : BATCH ))
  imsi=$(( IMSI_MMTC_START + done_n ))
  docker exec ran bash -c "UE_IMSI=$imsi UE_SST=$MMTC_SST UE_DNN=$MMTC_DNN envsubst < /opt/ran/ue-mmtc.yaml.tpl > /tmp/ue-mmtc-$done_n.yaml"
  docker exec -d ran bash -c "nohup nr-ue -c /tmp/ue-mmtc-$done_n.yaml -n $n > /var/log/ue-mmtc-$done_n.log 2>&1"
  want=$(( 5 + done_n + n )); t0=$(date +%s)
  until [ "$(count)" -ge "$want" ]; do
    if ! docker exec ran pgrep -x nr-gnb >/dev/null; then echo "KO : nr-gnb s'est arrêté au lot $done_n (+$n)"; exit 1; fi
    [ $(( $(date +%s) - t0 )) -gt 90 ] && { echo "KO : lot $done_n (+$n) : $(count)/$want après 90 s"; exit 1; }
    sleep 1
  done
  done_n=$(( done_n + n ))
  echo "lot OK : $done_n/$N mMTC ($(( $(date +%s) - t0 )) s)"
  sleep 3
done
docker exec ran list_ues.sh | awk -F, '{print $3}' | sort | uniq -c
