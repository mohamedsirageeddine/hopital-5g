# Monitoring et dashboards (membre 6)

Dossier propriétaire : **monitoring/** - seul le membre 6 le modifie (voir .github/CODEOWNERS).

## Démarrer / arrêter / tester
```bash
./create-network.sh        # une fois, à la racine
docker compose -f monitoring/docker-compose.yml --env-file .env up -d
docker compose -f monitoring/docker-compose.yml --env-file .env down
./monitoring/selftest.sh           # doit afficher OK
```

## Contenu du dossier
TODO (membre 6) : décrire les fichiers.

## Contrats à respecter
- Aucune IP, aucune clé en dur : tout vient du .env (variables en MAJUSCULES).
- Conteneurs de ce dossier : prometheus grafana cadvisor node-exporter blackbox-exporter
- Formats CSV et règles communes : docs/ARCHITECTURE.md
