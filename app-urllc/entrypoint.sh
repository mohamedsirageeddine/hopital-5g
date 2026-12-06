#!/usr/bin/env bash
set -Eeuo pipefail

ports=(
  "${IPERF_ECG_PORT:?IPERF_ECG_PORT absent}"
  "${IPERF_ROBOT_PORT:?IPERF_ROBOT_PORT absent}"
  "${IPERF_SPARE_PORT:?IPERF_SPARE_PORT absent}"
)
pids=()

cleanup() {
  for pid in "${pids[@]}"; do
    kill "$pid" 2>/dev/null || true
  done
  wait || true
}
trap cleanup EXIT
trap 'exit 0' INT TERM

for port in "${ports[@]}"; do
  [[ "$port" =~ ^[0-9]+$ ]] || {
    echo "Port iperf3 invalide: $port" >&2
    exit 2
  }
  iperf3 --server --port "$port" &
  pids+=("$!")
done

for port in "${ports[@]}"; do
  for _ in {1..20}; do
    if ss -lnt | grep -q ":$port"; then
      break
    fi
    sleep 0.5
  done

  if ! ss -lnt | grep -q ":$port"; then
    echo "iperf3 n'écoute pas sur le port $port" >&2
    exit 1
  fi
done

echo "Serveurs iperf3 prêts sur les ports ${ports[*]}"
wait -n "${pids[@]}"
