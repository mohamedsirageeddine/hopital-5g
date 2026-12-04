#!/usr/bin/env bash
set -Eeuo pipefail

BIN_DIR="/open5gs/install/bin"
CONFIG_DIR="/etc/open5gs"
LOG_DIR="/open5gs/install/var/log/open5gs"

PIDS=()

cleanup() {
    echo "Stopping Open5GS Core functions..."

    for pid in "${PIDS[@]}"; do
        kill -TERM "$pid" 2>/dev/null || true
    done

    for pid in "${PIDS[@]}"; do
        wait "$pid" 2>/dev/null || true
    done
}

trap cleanup EXIT
trap 'exit 0' INT TERM

mkdir -p "$LOG_DIR"

start_nf() {
    local component="$1"
    local config="$2"
    local pid

    if [[ ! -f "$CONFIG_DIR/$config" ]]; then
        echo "ERROR: Missing configuration $CONFIG_DIR/$config" >&2
        return 1
    fi

    echo "Starting ${component^^}..."

    "$BIN_DIR/open5gs-${component}d" -c "$CONFIG_DIR/$config" &
    pid=$!
    PIDS+=("$pid")

    sleep 2

    if ! kill -0 "$pid" 2>/dev/null; then
        wait "$pid" || true
        echo "ERROR: ${component^^} failed to start" >&2
        return 1
    fi

    echo "OK: ${component^^} process running"
}

# Start NRF and SCP first.
start_nf nrf nrf.yaml
start_nf scp scp.yaml

# Start the remaining control-plane functions.
start_nf udr udr.yaml
start_nf udm udm.yaml
start_nf ausf ausf.yaml
start_nf pcf pcf.yaml
start_nf nssf nssf.yaml
start_nf amf amf.yaml
start_nf smf smf.yaml

echo "All nine Open5GS Core functions started."

# Keep the container alive and detect unexpected process exits.
while true; do
    for pid in "${PIDS[@]}"; do
        if ! kill -0 "$pid" 2>/dev/null; then
            echo "ERROR: An Open5GS Core process exited unexpectedly." >&2
            exit 1
        fi
    done
    sleep 2
done
