#!/usr/bin/env bash
# selftest du module ran : affiche OK ou KO (code retour 0 / 1)
ko=0
ok() { echo "OK $1"; }
ko_() { echo "KO $1"; ko=1; }

if [ "$(docker inspect -f '{{.State.Running}}' ran 2>/dev/null)" = "true" ]; then
  ok "ran : conteneur démarré"
else
  ko_ "ran : conteneur absent ou arrêté"; exit 1
fi

# Outils UERANSIM
for b in nr-gnb nr-ue nr-cli; do
  docker exec ran test -x /opt/ueransim/$b && ok "$b présent" || ko_ "$b absent"
done
docker exec ran test -x /opt/ueransim/nr-binder && ok "nr-binder exécutable" || ko_ "nr-binder non exécutable"
docker exec ran grep -q '/opt/ueransim/libdevbnd.so' /opt/ueransim/nr-binder \
  && ok "nr-binder : chemin absolu" || ko_ "nr-binder : chemin relatif"

# Outils requis par les membres 4 et 5
for t in iperf3 jq bc python3 ip ping tcpdump envsubst; do
  docker exec ran which $t >/dev/null 2>&1 && ok "outil $t" || ko_ "outil $t manquant"
done

# Enregistrement d'un petit lot : 5 URLLC + 5 mMTC
res=$(docker exec ran launch_ues.sh 5 2>&1 | tail -n 1)
echo "$res"
want=$(echo "$res" | sed -E 's/.*voulus=([0-9]+).*/\1/')
got=$(echo "$res" | sed -E 's/.*enregistres=([0-9]+).*/\1/')
[ -n "$want" ] && [ "$want" = "$got" ] && ok "enregistrement $got/$want" || ko_ "enregistrement $got/$want"

n_u=$(docker exec ran list_ues.sh | grep -c ',urllc$' || true)
n_m=$(docker exec ran list_ues.sh | grep -c ',mmtc$'  || true)
[ "$n_u" -eq 5 ] && ok "5 interfaces URLLC (10.45.x)" || ko_ "URLLC : $n_u"
[ "$n_m" -eq 5 ] && ok "5 interfaces mMTC (10.46.x)"  || ko_ "mMTC : $n_m"

# Trafic réel à travers la 5G
U=$(docker exec ran list_ues.sh | grep urllc | head -1 | cut -d, -f1)
docker exec ran ping -c 2 -W 2 -I "$U" "${CORE_IP:-10.10.0.10}" >/dev/null 2>&1 \
  && ok "ping via $U (tunnel 5G)" || ko_ "ping via $U"

docker exec ran stop_ues.sh >/dev/null
exit $ko
