# Slice mMTC et analyse (membre 5)

Dossier propriétaire : **app-iot/** - seul le membre 5 le modifie (voir .github/CODEOWNERS).

## Démarrer / arrêter / tester
```bash
./create-network.sh        # une fois, à la racine
docker compose -f app-iot/docker-compose.yml --env-file .env up -d
docker compose -f app-iot/docker-compose.yml --env-file .env down
./app-iot/selftest.sh           # doit afficher OK
```

## Contenu du dossier
TODO (membre 5) : décrire les fichiers.

## Contrats à respecter
- Aucune IP, aucune clé en dur : tout vient du .env (variables en MAJUSCULES).
- Conteneurs de ce dossier : app-iot
- Formats CSV et règles communes : docs/ARCHITECTURE.md
