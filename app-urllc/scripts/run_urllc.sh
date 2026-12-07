#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

usage() {
  echo "Usage: $0 S1|S2|S3|S4|S5 on|off n_mmtc [runs=5] [first_run=1]" >&2
  exit 2
}

[[ $# -ge 3 && $# -le 5 ]] || usage
SC=${1^^}
MODE=${2,,}
N=$3
RUNS=${4:-5}
FIRST=${5:-1}

[[ "$N" =~ ^[0-9]+$ && "$RUNS" =~ ^[1-9][0-9]*$ && "$FIRST" =~ ^[1-9][0-9]*$ ]] || usage

case "$SC:$MODE" in
  S1:on) [[ "$N" -eq 0 ]] || usage ;;
  S2:on) [[ "$N" =~ ^(10|50|100|200|500)$ ]] || usage ;;
  S3:off) [[ "$N" =~ ^(10|50|100|200|500)$ ]] || usage ;;
  S4:on|S4:off) [[ "$N" -eq 500 ]] || usage ;;
  S5:on) ;;
  *) usage ;;
esac

for tool in list_ues.sh nr-binder iperf3 ping jq awk cut sort bc; do
  command -v "$tool" >/dev/null || { echo "Outil manquant: $tool" >&2; exit 1; }
done

: "${URLLC_IP:?URLLC_IP absent}"
: "${IPERF_ECG_PORT:?IPERF_ECG_PORT absent}"
: "${IPERF_ROBOT_PORT:?IPERF_ROBOT_PORT absent}"

ROWS=$(list_ues.sh)
LINE=$(printf '%s\n' "$ROWS" | grep ',urllc$' | head -n1)
[[ -n "$LINE" ]] || { echo "Aucun UE URLLC" >&2; exit 1; }

IFC=$(printf '%s\n' "$LINE" | cut -d, -f1)
IP=$(printf '%s\n' "$LINE" | cut -d, -f2)
N_URLLC=$(printf '%s\n' "$ROWS" | grep -c ',urllc$' || true)
N_MMTC_ACTUAL=$(printf '%s\n' "$ROWS" | grep -c ',mmtc$' || true)

[[ "$N_URLLC" -eq 5 && "$N_MMTC_ACTUAL" -eq "$N" && "$IP" == 10.45.* && "$IFC" == uesimtun* ]] || {
  echo "UE attendus: 5 URLLC et $N mMTC; trouvés: $N_URLLC URLLC et $N_MMTC_ACTUAL mMTC" >&2
  exit 1
}

mkdir -p /results/urllc/raw /results/prom
OUT="/results/urllc/${SC}_${MODE}_${N}.csv"
[[ -s "$OUT" ]] || echo 'scenario,slicing,n_mmtc,run,timestamp,latence_moy_ms,latence_max_ms,gigue_ms,perte_pct,debit_mbps' > "$OUT"
TOTAL=0

for ((i=0; i<RUNS; i++)); do
  R=$((FIRST+i))
  if grep -q "^$SC,$MODE,$N,$R," "$OUT"; then
    echo "Run $R déjà présent dans $OUT" >&2
    exit 1
  fi

  F="/results/urllc/raw/${SC}_${MODE}_${N}_run${R}"
  echo "Run $R : UE $IP via $IFC"

  nr-binder "$IP" iperf3 -c "$URLLC_IP" -p "$IPERF_ECG_PORT" -u -b 100k -l 32 -t 55 -J > "$F.ecg.json" &
  E=$!
  nr-binder "$IP" iperf3 -c "$URLLC_IP" -p "$IPERF_ROBOT_PORT" -u -b 5M -l 1000 -t 55 -J > "$F.robot.json" &
  B=$!
  ping -c 1000 -i 0.05 -I "$IFC" "$URLLC_IP" > "$F.ping.txt" 2>&1 &
  P=$!

  wait "$E" || { echo "iperf3 ECG a échoué" >&2; exit 1; }
  wait "$B" || { echo "iperf3 robot a échoué" >&2; exit 1; }
  wait "$P" || { echo "ping a échoué; voir $F.ping.txt" >&2; exit 1; }

  J1=$(jq -er '.end.sum_received.jitter_ms // .end.sum.jitter_ms' "$F.ecg.json")
  J2=$(jq -er '.end.sum_received.jitter_ms // .end.sum.jitter_ms' "$F.robot.json")
  L1=$(jq -er '.end.sum_received.lost_percent // .end.sum.lost_percent' "$F.ecg.json")
  L2=$(jq -er '.end.sum_received.lost_percent // .end.sum.lost_percent' "$F.robot.json")
  PK=$(jq -r '.end.sum_sent.packets // .end.sum.packets // 0' "$F.ecg.json")
  BR=$(jq -r '.end.sum_sent.bits_per_second // .end.sum.bits_per_second // 0' "$F.robot.json")
  [[ "$PK" -gt 0 ]] || { echo "Statistiques iperf3 absentes" >&2; exit 1; }

  RTT_LINE=$(grep -E 'rtt min/avg/max/mdev|round-trip' "$F.ping.txt" | tail -n1)
  RTT=${RTT_LINE#*= }
  AVG=$(printf '%s\n' "$RTT" | cut -d/ -f2)
  MAX=$(printf '%s\n' "$RTT" | cut -d/ -f3)
  [[ -n "$AVG" && -n "$MAX" ]] || { echo "Statistiques RTT introuvables" >&2; exit 1; }

  G=$(printf '%s\n' "$J1" "$J2" | sort -n | tail -n1)
  LOSS=$(printf '%s\n' "$L1" "$L2" | sort -n | tail -n1)
  RATE=$(printf '%s\n' "$BR" | bc -l | awk '{printf "%.6f", $1/1000000}')
  TOTAL=$((TOTAL+PK))

  printf '%s,%s,%s,%s,%s,%s,%s,%s,%s,%s\n' "$SC" "$MODE" "$N" "$R" "$(date -Iseconds)" "$AVG" "$MAX" "$G" "$LOSS" "$RATE" >> "$OUT"

  {
    printf 'urllc_latency_avg_ms{scenario="%s",slicing="%s",n_mmtc="%s"} %s\n' "$SC" "$MODE" "$N" "$AVG"
    printf 'urllc_latency_max_ms{scenario="%s",slicing="%s",n_mmtc="%s"} %s\n' "$SC" "$MODE" "$N" "$MAX"
    printf 'urllc_jitter_ms{scenario="%s",slicing="%s",n_mmtc="%s"} %s\n' "$SC" "$MODE" "$N" "$G"
    printf 'urllc_loss_percent{scenario="%s",slicing="%s",n_mmtc="%s"} %s\n' "$SC" "$MODE" "$N" "$LOSS"
  } > /results/prom/urllc.prom.tmp
  mv /results/prom/urllc.prom.tmp /results/prom/urllc.prom

  echo "Run $R : lat=${AVG}ms, max=${MAX}ms, gigue=${G}ms, pertes=${LOSS}%, paquets ECG=$PK"
done

echo "CSV: $OUT"
echo "Paquets ECG cumulés dans cette série: $TOTAL"
if (( RUNS >= 5 && TOTAL < 100000 )); then
  echo "ATTENTION: moins de 100000 paquets ECG; cible de pertes non validée." >&2
fi

# Permissions des fichiers de resultats
chmod -R a+rwX /results/urllc /results/prom
