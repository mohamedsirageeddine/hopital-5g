#!/usr/bin/env bash
set -euo pipefail

KO=0

ok() {
  echo "OK : $*"
}

fail() {
  echo "KO : $*" >&2
  KO=1
}

running() {
  [[ "$(docker inspect -f '{{.State.Running}}' "$1" 2>/dev/null)" == "true" ]]
}

echo "===== SELFTEST URLLC ====="

if running app-urllc; then
  ok "Conteneur app-urllc actif"
else
  fail "Conteneur app-urllc absent ou arrêté"
  exit 1
fi

if docker exec app-urllc sh -c '
  for p in "$IPERF_ECG_PORT" "$IPERF_ROBOT_PORT" "$IPERF_SPARE_PORT"; do
    [ -n "$p" ] || exit 1
    ss -lnt | grep -Eq ":${p}[[:space:]]" || exit 1
  done
'; then
  ok "Les trois ports iperf3 écoutent"
else
  fail "Serveurs iperf3 indisponibles"
fi

if running ran; then
  ok "Conteneur RAN actif"
else
  fail "Conteneur RAN absent ou arrêté"
  exit 1
fi

if docker exec ran pgrep -x nr-gnb >/dev/null; then
  ok "Processus gNB actif"
else
  fail "Processus gNB absent"
  exit 1
fi

if docker exec ran bash -c '
  set -euo pipefail

  ROWS=$(list_ues.sh)
  COUNT=$(echo "$ROWS" | grep -c ",urllc$" || true)

  echo "UE URLLC disponibles : $COUNT"
  [[ "$COUNT" -eq 5 ]]

  LINE=$(echo "$ROWS" | awk -F, \
    '\''$3=="urllc" && !found {print; found=1}'\'')

  IFC=$(echo "$LINE" | cut -d, -f1)
  IP=$(echo "$LINE" | cut -d, -f2)

  [[ "$IP" == 10.45.* ]]
  [[ "$IFC" == uesimtun* ]]

  echo "Interface : $IFC"
  echo "Adresse UE : $IP"

  ping -I "$IFC" -c 5 -W 2 "$URLLC_IP"

  TMP=$(mktemp)
  trap '\''rm -f "$TMP"'\'' EXIT

  nr-binder "$IP" iperf3 \
    -c "$URLLC_IP" \
    -p "$IPERF_SPARE_PORT" \
    -u -b 1M -t 3 -J > "$TMP"

  jq -e --arg ip "$IP" \
    '\''.start.connected[0].local_host == $ip'\'' \
    "$TMP" >/dev/null

  jq -e '\''
    (.end.sum_received.lost_percent //
     .end.sum.lost_percent) as $loss |
    ($loss | type == "number") and
    ($loss == 0)
  '\'' "$TMP" >/dev/null

  echo "Source UE et pertes UDP vérifiées"
'; then
  ok "Test fonctionnel URLLC réussi"
else
  fail "Test fonctionnel URLLC échoué"
fi

echo "=========================="

if [[ "$KO" -eq 0 ]]; then
  echo "OK : SELFTEST URLLC REUSSI"
else
  echo "KO : SELFTEST URLLC ECHOUE"
fi

exit "$KO"
