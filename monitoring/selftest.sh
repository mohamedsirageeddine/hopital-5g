#!/usr/bin/env bash
# Affiche OK si tout le monitoring fonctionne, sinon KO avec la raison
ok=1
for c in prometheus grafana cadvisor node-exporter blackbox; do
if docker ps --format '{{.Names}}' | grep -qx "$c"; then echo " $c : lancé"
else echo "KO: conteneur $c absent"; ok=0; fi
done
docker exec prometheus wget -qO- http://localhost:9090/-/ready >/dev/null 2>&1 \
|| { echo "KO: Prometheus pas prêt"; ok=0; }
docker exec grafana wget -qO- http://localhost:3000/api/health 2>/dev/null | grep -q '"ok"' \
|| { echo "KO: Grafana pas prêt"; ok=0; }docker exec prometheus wget -qO- 'http://localhost:9090/api/v1/rules' 2>/dev/null | grep -q UPF2Down \
|| { echo "KO: règle UPF2Down non chargée"; ok=0; }
if [ $ok -eq 1 ]; then echo "OK"; else echo "KO"; exit 1; fi
