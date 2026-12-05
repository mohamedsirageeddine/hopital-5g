#!/usr/bin/env bash
set -Eeuo pipefail

: "${URLLC_SUBNET:?Missing URLLC_SUBNET}"
: "${URLLC_GW:?Missing URLLC_GW}"
: "${SLICING_MODE:?Missing SLICING_MODE}"

if [[ "$SLICING_MODE" == "on" ]]; then
    exec /opt/core/scripts/start-upf.sh \
        "$URLLC_SUBNET" "$URLLC_GW"

elif [[ "$SLICING_MODE" == "off" ]]; then
    : "${MMTC_SUBNET:?Missing MMTC_SUBNET}"
    : "${MMTC_GW:?Missing MMTC_GW}"

    exec /opt/core/scripts/start-upf.sh \
        "$URLLC_SUBNET" "$URLLC_GW" \
        "$MMTC_SUBNET" "$MMTC_GW"

else
    echo "ERROR: SLICING_MODE must be on or off" >&2
    exit 1
fi

