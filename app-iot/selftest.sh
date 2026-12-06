#!/usr/bin/env bash
# app-iot/selftest.sh : affiche OK ou KO (ne pas lancer pendant une mesure : il remet le compteur à zéro)
cd "$(dirname "$0")/.."
set -a; source .env; set +a
ko=0
docker ps --format '{{.Names}}' | grep -qx app-iot \
  && echo "OK conteneur app-iot" || { echo "KO conteneur app-iot"; ko=1; }
docker kill -s USR2 app-iot >/dev/null 2>&1
docker run --rm --network net5g -e IOT_IP="$IOT_IP" python:3.12-slim python3 -c "
import socket,json,os
s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)
[s.sendto(json.dumps({'ue_id':i}).encode(),(os.environ['IOT_IP'],6000)) for i in range(5)]" >/dev/null 2>&1
docker kill -s USR1 app-iot >/dev/null 2>&1; sleep 1
n=$(docker exec app-iot python3 -c "import json;print(sum(json.load(open('/tmp/iot_stats.json'))['recv'].values()))" 2>/dev/null || echo 0)
[ "$n" -ge 5 ] && echo "OK récepteur UDP ($n messages reçus)" || { echo "KO récepteur UDP ($n messages reçus)"; ko=1; }
exit $ko
