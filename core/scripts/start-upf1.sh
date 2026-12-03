#!/usr/bin/env bash
set -Eeuo pipefail
: "${URLLC_SUBNET:?Missing URLLC_SUBNET}"
: "${URLLC_GW:?Missing URLLC_GW}"
exec /opt/core/scripts/start-upf.sh "$URLLC_SUBNET" "$URLLC_GW"
