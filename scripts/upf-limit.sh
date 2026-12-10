#!/usr/bin/env bash
# Pose ou retire un goulot de débit (tc tbf) sur les UPF actifs, pour rendre l'effet du slicing mesurable.
# usage : ./scripts/upf-limit.sh set [débit=12mbit] | del | show
set -euo pipefail
ACTION="${1:?usage: $0 set [débit] | del | show}"; RATE="${2:-12mbit}"
for u in upf1 upf2; do
  docker ps --format '{{.Names}}' | grep -qx "$u" || continue
  case "$ACTION" in
    set)  docker exec "$u" tc qdisc del dev eth0 root 2>/dev/null || true
          docker exec "$u" tc qdisc add dev eth0 root tbf rate "$RATE" burst 32kbit latency 50ms
          echo "$u : limite $RATE posée" ;;
    del)  docker exec "$u" tc qdisc del dev eth0 root 2>/dev/null || true; echo "$u : limite retirée" ;;
    show) echo "== $u"; docker exec "$u" tc -s qdisc show dev eth0 | head -n 3 ;;
    *) echo "action inconnue"; exit 2 ;;
  esac
done
