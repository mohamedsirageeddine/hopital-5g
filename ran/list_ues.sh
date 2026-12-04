#!/usr/bin/env bash
# Sortie : interface,IP,slice   (10.45.x = urllc, 10.46.x = mmtc)
ip -o -4 addr show | awk '/uesimtun/ {split($4,a,"/"); print $2","a[1]}' | sort -V | \
while IFS=, read -r ifc ip; do
  case $ip in
    10.45.*) s=urllc;;
    10.46.*|10.47.*|10.48.*|10.49.*) s=mmtc;;
    *) s=autre;;
  esac
  echo "$ifc,$ip,$s"
done
