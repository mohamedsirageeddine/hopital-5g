# Coeur 5G (Open5GS) (membre 2)

Dossier propriétaire : **core/** - seul le membre 2 le modifie (voir .github/CODEOWNERS).

## Démarrer / arrêter / tester
```bash
./create-network.sh        # une fois, à la racine
docker compose -f core/docker-compose.yml --env-file .env up -d
docker compose -f core/docker-compose.yml --env-file .env down
./core/selftest.sh           # doit afficher OK
```

## Contenu du dossier
TODO (membre 2) : décrire les fichiers.

## Contrats à respecter
- Aucune IP, aucune clé en dur : tout vient du .env (variables en MAJUSCULES).
- Conteneurs de ce dossier : mongo core upf1 upf2
- Formats CSV et règles communes : docs/ARCHITECTURE.md
