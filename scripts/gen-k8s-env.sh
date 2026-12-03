#!/usr/bin/env bash
# Génère k8s/base/config.env (sans KEY/OPC) et k8s/base/secret.env (KEY/OPC) depuis .env.
# Les IP Docker 10.10.0.x des fonctions réseau sont remplacées par des clusterIP fixes.
set -euo pipefail
cd "$(dirname "$0")/.."
grep -v -E '^(#|$)' .env | grep -v -E '^(KEY|OPC)=' | sed -E \
 -e 's/^MONGO_IP=.*/MONGO_IP=10.43.10.9/' -e 's/^CORE_IP=.*/CORE_IP=10.43.10.10/' \
 -e 's/^UPF1_IP=.*/UPF1_IP=10.43.10.11/' -e 's/^UPF2_IP=.*/UPF2_IP=10.43.10.12/' \
 -e 's/^URLLC_IP=.*/URLLC_IP=10.43.10.40/' -e 's/^IOT_IP=.*/IOT_IP=10.43.10.50/' \
 -e 's/^PROM_IP=.*/PROM_IP=10.43.10.60/' > k8s/base/config.env
grep -E '^(KEY|OPC)=' .env > k8s/base/secret.env
echo "k8s/base/config.env et secret.env générés"
