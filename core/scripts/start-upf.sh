#!/usr/bin/env bash
set -Eeuo pipefail

UE_SUBNET="$1"
UE_GATEWAY="$2"
PREFIX="${UE_SUBNET##*/}"
CONFIG_FILE="/etc/open5gs/upf.yaml"
UPF_BIN="/open5gs/install/bin/open5gs-upfd"
UPF_PID=""

if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "ERROR: Missing $CONFIG_FILE" >&2
    exit 1
fi

cleanup() {
    if [[ -n "$UPF_PID" ]] && kill -0 "$UPF_PID" 2>/dev/null; then
        kill "$UPF_PID" 2>/dev/null || true
        wait "$UPF_PID" 2>/dev/null || true
    fi
}
trap cleanup EXIT
trap 'exit 0' INT TERM

# Start Open5GS; it creates ogstun.
"$UPF_BIN" -c "$CONFIG_FILE" &
UPF_PID=$!

# Wait for the tunnel interface.
for attempt in $(seq 1 15); do
    if ! kill -0 "$UPF_PID" 2>/dev/null; then
        wait "$UPF_PID" || true
        echo "ERROR: UPF exited during startup" >&2
        exit 1
    fi

    if ip link show dev ogstun >/dev/null 2>&1; then
        break
    fi
    sleep 1
done

if ! ip link show dev ogstun >/dev/null 2>&1; then
    echo "ERROR: ogstun was not created" >&2
    exit 1
fi

# Configure the UE tunnel gateway.
ip address replace "${UE_GATEWAY}/${PREFIX}" dev ogstun
ip link set dev ogstun up
sysctl -w net.ipv4.ip_forward=1 >/dev/null

# Configure NAT without duplicating the rule.
if ! iptables -t nat -C POSTROUTING \
    -s "$UE_SUBNET" ! -o ogstun -j MASQUERADE 2>/dev/null; then
    iptables -t nat -A POSTROUTING \
        -s "$UE_SUBNET" ! -o ogstun -j MASQUERADE
fi

echo "UPF networking ready: ${UE_GATEWAY}/${PREFIX}, subnet=${UE_SUBNET}"

wait "$UPF_PID"
