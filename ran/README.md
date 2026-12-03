# Radio : gNB et UE (UERANSIM) (membre 3)

Dossier propriétaire : **ran/** - seul le membre 3 le modifie (voir .github/CODEOWNERS).

## Démarrer / arrêter / tester
```bash
./create-network.sh        # une fois, à la racine
docker compose -f ran/docker-compose.yml --env-file .env up -d
docker compose -f ran/docker-compose.yml --env-file .env down
./ran/selftest.sh           # doit afficher OK
```

## Contenu du dossier
TODO (membre 3) : décrire les fichiers.

## Contrats à respecter
- Aucune IP, aucune clé en dur : tout vient du .env (variables en MAJUSCULES).
- Conteneurs de ce dossier : ran
- Formats CSV et règles communes : docs/ARCHITECTURE.md
