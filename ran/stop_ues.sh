#!/usr/bin/env bash
# Arrête tous les UE (le gNB reste actif) et attend la suppression des interfaces
pkill -x nr-ue 2>/dev/null || true
for i in $(seq 1 60); do
  [ "$(ip -o link | grep -c uesimtun || true)" -eq 0 ] && break
  sleep 1
done
echo "UE arrêtés (interfaces restantes : $(ip -o link | grep -c uesimtun || true))"
