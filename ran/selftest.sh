#!/usr/bin/env bash
# selftest du module ran : affiche OK ou KO (code retour 0 / 1)
ko=0
ok()  { echo "OK $1"; }
bad() { echo "KO $1"; ko=1; }

if [ "$(docker inspect -f '{{.State.Running}}' ran 2>/dev/null)" = "true" ]; then
  ok "ran : conteneur démarré"
else
  bad "ran : conteneur absent ou arrêté"; exit 1
fi

# Outils UERANSIM
for b in nr-gnb nr-ue nr-cli; do
  if docker exec ran test -x /opt/ueransim/$b; then ok "$b présent"; else bad "$b absent"; fi
done
if docker exec ran test -x /opt/ueransim/nr-binder; then ok "nr-binder exécutable"; else bad "nr-binder non exécutable"; fi
if docker exec ran grep -q '/opt/ueransim/libdevbnd.so' /opt/ueransim/nr-binder; then
  ok "nr-binder : chemin absolu"
else
  bad "nr-binder : chemin relatif"
fi

# Outils requis par les membres 4 et 5
for t in iperf3 jq bc python3 ip ping tcpdump envsubst; do
  if docker exec ran which "$t" >/dev/null 2>&1; then ok "outil $t"; else bad "outil $t manquant"; fi
done

# Enregistrement d'un petit lot : 5 URLLC + 5 mMTC
res=$(docker exec ran launch_ues.sh 5 2>&1 | tail -n 1)
echo "$res"
want=$(echo "$res" | sed -E 's/.*voulus=([0-9]+).*/\1/')
got=$(echo "$res" | sed -E 's/.*enregistres=([0-9]+).*/\1/')
if [ -n "$want" ] && [ "$want" = "$got" ]; then ok "enregistrement $got/$want"; else bad "enregistrement $got/$want"; fi

n_u=$(docker exec ran list_ues.sh | grep -c ',urllc$' || true)
n_m=$(docker exec ran list_ues.sh | grep -c ',mmtc$' || true)
if [ "$n_u" -eq 5 ]; then ok "5 interfaces URLLC (10.45.x)"; else bad "URLLC : $n_u"; fi
if [ "$n_m" -eq 5 ]; then ok "5 interfaces mMTC (10.46.x)"; else bad "mMTC : $n_m"; fi

# Trafic réel à travers la 5G
U=$(docker exec ran list_ues.sh | grep urllc | head -1 | cut -d, -f1)
if [ -n "$U" ] && docker exec ran ping -c 2 -W 2 -I "$U" 10.10.0.10 >/dev/null 2>&1; then
  ok "ping via $U (tunnel 5G)"
else
  bad "ping via $U"
fi

docker exec ran stop_ues.sh >/dev/null
exit $ko
