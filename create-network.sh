#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
set -a; source .env; set +a
if docker network inspect "$NET_NAME" >/dev/null 2>&1; then
  echo "Réseau $NET_NAME déjà présent"; exit 0
fi
docker network create --driver bridge --subnet "$NET_SUBNET" --gateway "$HOST_IP" \
  -o "com.docker.network.bridge.name=$NET_BRIDGE" "$NET_NAME"
echo "Réseau $NET_NAME créé ($NET_SUBNET, bridge $NET_BRIDGE)"
