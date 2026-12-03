# Slice URLLC : soins critiques (membre 4)

Dossier propriétaire : **app-urllc/** - seul le membre 4 le modifie (voir .github/CODEOWNERS).

## Démarrer / arrêter / tester
```bash
./create-network.sh        # une fois, à la racine
docker compose -f app-urllc/docker-compose.yml --env-file .env up -d
docker compose -f app-urllc/docker-compose.yml --env-file .env down
./app-urllc/selftest.sh           # doit afficher OK
```

## Contenu du dossier
TODO (membre 4) : décrire les fichiers.

## Contrats à respecter
- Aucune IP, aucune clé en dur : tout vient du .env (variables en MAJUSCULES).
- Conteneurs de ce dossier : app-urllc
- Formats CSV et règles communes : docs/ARCHITECTURE.md
