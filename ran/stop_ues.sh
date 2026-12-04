#!/usr/bin/env bash
# Arrête tous les UE (le gNB reste actif)
pkill -x nr-ue 2>/dev/null || true
sleep 2
echo "UE arrêtés (interfaces restantes : $(ip -o link | grep -c uesimtun || true))"
