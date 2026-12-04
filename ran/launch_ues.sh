#!/usr/bin/env bash
# usage : launch_ues.sh <N_mmtc> [N_urllc]    ex : launch_ues.sh 100
# Affiche une ligne "REG voulus=.. enregistres=.. duree_s=.." lue par le membre 5.
set -euo pipefail

N="${1:?nombre UE mMTC}"
NU="${2:-${N_URLLC:-5}}"
TIMEOUT="${UE_LAUNCH_TIMEOUT_S:-120}"
ulimit -n "${ULIMIT_NOFILE:-65536}" || true

count_ifaces() { ip -o link | grep -c 'uesimtun' || true; }

wait_ifaces() {
  local want="$1" start now
  start=$(date +%s)
  while [ "$(count_ifaces)" -lt "$want" ]; do
    now=$(date +%s)
    if [ $((now - start)) -gt "$TIMEOUT" ]; then break; fi
    sleep 1
  done
}

# Rendu des configurations
UE_IMSI=$IMSI_URLLC_START UE_SST=$URLLC_SST UE_DNN=$URLLC_DNN \
  envsubst < /opt/ran/ue-urllc.yaml.tpl > /tmp/ue-urllc.yaml
UE_IMSI=$IMSI_MMTC_START UE_SST=$MMTC_SST UE_DNN=$MMTC_DNN \
  envsubst < /opt/ran/ue-mmtc.yaml.tpl > /tmp/ue-mmtc.yaml
envsubst < /opt/ran/gnb.yaml.tpl > /tmp/gnb.yaml

# gNB : demarre une seule fois
if ! pgrep -x nr-gnb > /dev/null; then
  nohup nr-gnb -c /tmp/gnb.yaml > /var/log/gnb.log 2>&1 &
  sleep 3
fi

# Base propre
pkill -x nr-ue 2> /dev/null || true
sleep 2

t0=$(date +%s)

# 1) URLLC d'abord : uesimtun0..NU-1 = URLLC
if [ "$NU" -gt 0 ]; then
  nohup nr-ue -c /tmp/ue-urllc.yaml -n "$NU" > /var/log/ue-urllc.log 2>&1 &
  wait_ifaces "$NU"
fi

# 2) puis mMTC
nohup nr-ue -c /tmp/ue-mmtc.yaml -n "$N" > /var/log/ue-mmtc.log 2>&1 &
want=$((N + NU))
wait_ifaces "$want"

got=$(count_ifaces)
now=$(date +%s)
elapsed=$((now - t0))
echo "REG voulus=$want enregistres=$got duree_s=$elapsed"
