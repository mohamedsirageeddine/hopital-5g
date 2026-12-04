#!/usr/bin/env bash
set -Eeuo pipefail
: "${MMTC_SUBNET:?Missing MMTC_SUBNET}"
: "${MMTC_GW:?Missing MMTC_GW}"
exec /opt/core/scripts/start-upf.sh "$MMTC_SUBNET" "$MMTC_GW"
