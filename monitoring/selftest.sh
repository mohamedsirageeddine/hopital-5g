#!/usr/bin/env bash
# selftest : affiche OK ou KO (code retour 0 / 1). Le membre responsable AJOUTE ses vérifications.
CONTAINERS="prometheus grafana cadvisor node-exporter blackbox-exporter"
ko=0
for c in $CONTAINERS; do
  if [ "$(docker inspect -f '{{.State.Running}}' "$c" 2>/dev/null)" = "true" ]; then
    echo "OK $c : conteneur démarré"
  else
    echo "KO $c : conteneur absent ou arrêté"; ko=1
  fi
done
# TODO : ajouter ici les vrais tests (ports, métriques, ping, enregistrement...)
exit $ko
