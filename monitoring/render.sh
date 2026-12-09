#!/usr/bin/env bash
# Génère prometheus/prometheus.yml à partir du modèle et du .env
set -e
cd "$(dirname "$0")"
set -a; source ../.env; set +a
VARS="CORE_IP UPF1_IP UPF2_IP CADVISOR_IP NODEEXP_IP BLACKBOX_IP AMF_METRICS_PORT SMF_METRICS_PORT UPF1_METRICS_PORT UPF2_METRICS_PORT"
for v in $VARS; do
[ -n "${!v}" ] || { echo "ERREUR : variable $v absente du .env"; exit 1; }
done
envsubst "$(printf '${%s} ' $VARS)" < prometheus/prometheus.yml.tpl > prometheus/prometheus.yml
echo "prometheus.yml généré : AMF=$CORE_IP:$AMF_METRICS_PORT SMF=$CORE_IP:$SMF_METRICS_PORT UPF1=$UPF1_IP:$UPF1_METRICS_PORT UPF2=$UPF2_IP:$UPF2_METRICS_PORT"
