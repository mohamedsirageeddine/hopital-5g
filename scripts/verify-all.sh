#!/usr/bin/env bash
# Vérifie toute la plateforme après un clone : démarrage, selftests, 500 UE, trafic 5G, mode off puis on.
# usage : ./scripts/verify-all.sh [both|on|off]        (≈ 10 min, hors première construction des images)
# Les journaux détaillés sont dans /tmp/verify-*.log. Le .env est remis en SLICING_MODE=on à la fin.
cd "$(dirname "$0")/.."
WHICH="${1:-both}"
PASS=0; FAIL=0
ok()  { echo "  OK  $*"; PASS=$((PASS+1)); }
ko()  { echo "  KO  $*"; FAIL=$((FAIL+1)); }
chk() { local msg="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$msg"; else ko "$msg"; fi; }
envval() { grep "^$1=" .env | head -n1 | cut -d= -f2; }
sessions() { docker logs "$1" 2>&1 | grep -oE 'Number of UPF-Sessions is now [0-9]+' | tail -n1 | grep -oE '[0-9]+$'; }

check_mode() {
  local mode="$1" URLLC_IP; URLLC_IP=$(envval URLLC_IP)
  echo; echo "===== Mode $mode ====="
  if ./scripts/start-all.sh "$mode" >"/tmp/verify-start-$mode.log" 2>&1; then ok "start-all.sh $mode"
  else ko "start-all.sh $mode (voir /tmp/verify-start-$mode.log)"; return; fi
  chk "ran/selftest.sh" ./ran/selftest.sh
  docker compose -f app-iot/docker-compose.yml --env-file .env up -d >"/tmp/verify-iot-$mode.log" 2>&1
  chk "app-iot/selftest.sh" ./app-iot/selftest.sh
  if ./scripts/launch-ues-progressive.sh 500 >"/tmp/verify-ues-$mode.log" 2>&1; then ok "500 UE mMTC + 5 URLLC enregistrés par lots"
  else ko "enregistrement par lots (voir /tmp/verify-ues-$mode.log)"; return; fi
  local n_m n_u; n_m=$(docker exec ran list_ues.sh | grep -c ',mmtc$'); n_u=$(docker exec ran list_ues.sh | grep -c ',urllc$')
  if [ "$n_m" -eq 500 ] && [ "$n_u" -eq 5 ]; then ok "interfaces : $n_m mMTC et $n_u URLLC"; else ko "interfaces : $n_m mMTC et $n_u URLLC"; fi
  chk "gNB actif" docker exec ran pgrep -x nr-gnb
  local s1 s2; s1=$(sessions upf1); s2=$(sessions upf2)
  if [ "$mode" = on ]; then
    [ "${s1:-0}" -eq 5 ] && [ "${s2:-0}" -eq 500 ] && ok "sessions : UPF1=$s1 (URLLC), UPF2=$s2 (mMTC)" || ko "sessions : UPF1=${s1:-?} UPF2=${s2:-?} (attendu 5 et 500)"
  else
    [ "${s1:-0}" -eq 505 ] && ok "sessions : UPF1=$s1 (tout sur UPF1)" || ko "sessions : UPF1=${s1:-?} (attendu 505)"
    docker ps --format '{{.Names}}' | grep -qx upf2 && ko "upf2 devrait être arrêté en mode off" || ok "upf2 arrêté"
  fi
  local ip ifc out
  ip=$(docker exec ran list_ues.sh | grep ',urllc$' | head -n1 | cut -d, -f2); ifc=$(docker exec ran list_ues.sh | grep ',urllc$' | head -n1 | cut -d, -f1)
  out=$(docker exec ran ping -c 5 -I "$ifc" "$URLLC_IP" 2>&1)
  if echo "$out" | grep -q 'ttl=63' && echo "$out" | grep -q ' 0% packet loss'; then ok "ping URLLC dans le tunnel 5G (TTL 63, 0 % de perte)"; else ko "ping URLLC via $ifc"; fi
  out=$(docker exec ran ping -c 3 -I "$(docker exec ran list_ues.sh | grep ',mmtc$' | tail -n1 | cut -d, -f1)" "$URLLC_IP" 2>&1)
  echo "$out" | grep -q ' 0% packet loss' && ok "ping du dernier UE mMTC" || ko "ping du dernier UE mMTC"
  out=$(docker exec ran bash -c "nr-binder $ip iperf3 -c $URLLC_IP -p $(envval IPERF_SPARE_PORT) -u -b 1M -t 3" 2>&1)
  loss=$(echo "$out" | grep receiver | grep -oE '\([0-9.eE+-]+%\)' | tr -d '()%' | head -n1)
  if awk -v l="${loss:-100}" 'BEGIN{exit !(l<=1)}'; then ok "iperf3 UDP 1 Mb/s via l'UE URLLC : perte ${loss} % (seuil 1 %)"; else ko "iperf3 UDP via l'UE URLLC (perte ${loss:-?} %)"; fi
  out=$(docker exec ran python3 /scripts/iot/gen_iot.py 5 2>&1 | tail -n1)
  echo "$out" | grep -q 'SENT=' && ok "générateur IoT : $out" || ko "générateur IoT (sortie : $out)"
  chk "app-urllc/selftest.sh" ./app-urllc/selftest.sh
}

echo "== Prérequis"
chk "docker utilisable" docker info
chk "docker compose v2" docker compose version
chk "envsubst installé (paquet gettext-base)" command -v envsubst
chk "espace disque libre >= 6 Go" test "$(df --output=avail -BG / | tail -n1 | tr -dc '0-9')" -ge 6
echo "VM : $(nproc) vCPU, $(free -g | awk '/Mem:/{print $2}') Go de RAM"

case "$WHICH" in
  both) check_mode off; check_mode on ;;
  on|off) check_mode "$WHICH" ;;
  *) echo "usage : $0 [both|on|off]"; exit 2 ;;
esac
sed -i 's/^SLICING_MODE=.*/SLICING_MODE=on/' .env
echo; echo "===== Résultat : $PASS OK, $FAIL KO ====="
[ "$FAIL" -eq 0 ]
