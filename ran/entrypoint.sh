#!/usr/bin/env bash
# Rend la config du gNB puis garde le conteneur vivant
set -euo pipefail
envsubst < /opt/ran/gnb.yaml.tpl > /tmp/gnb.yaml
exec sleep infinity
