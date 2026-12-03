#!/usr/bin/env bash
cd "$(dirname "$0")/.."
ko=0
for d in core ran app-urllc app-iot monitoring; do
  if [ -x "$d/selftest.sh" ]; then "./$d/selftest.sh" || ko=1
  else echo "KO $d : selftest.sh manquant"; ko=1; fi
done
if [ $ko -eq 0 ]; then echo "=== TOUT EST OK ==="; else echo "=== AU MOINS UN KO ==="; fi
exit $ko
