# Cœur 5G (Open5GS) - membre 2

Cœur 5G SA avec 2 UPF : UPF1 = slice URLLC (DNN `critical`, 5QI 82), UPF2 = slice mMTC (DNN `iot`, 5QI 9).
Conteneurs : `mongo` (10.10.0.9), `core` (10.10.0.10), `upf1` (10.10.0.11), `upf2` (10.10.0.12).
Slices identifiées par le SST seul (URLLC = 2, mMTC = 3). Toute la configuration vient du `.env` racine.

## Avant de commencer
- Docker et Docker Compose v2, votre utilisateur dans le groupe `docker`
- Accès Internet (téléchargement d'images, la première fois peut prendre plusieurs minutes)
- `envsubst` : `sudo apt install -y gettext-base`

## Démarrage après un clone (suivre l'ordre, depuis la racine du dépôt)
```bash
git clone https://github.com/mohamedsirageeddine/hopital-5g.git
cd hopital-5g

./create-network.sh                                       # 1. réseau Docker net5g
docker build -t hopital5g-core:test core/                 # 2. construire l'image du cœur
chmod +x core/scripts/*.sh
./core/scripts/render-configs.sh                          # 3. générer les configs dans core/generated/
docker compose -f core/docker-compose.yml --env-file .env up -d      # 4. démarrer le cœur
sleep 20
./core/scripts/create-subscribers.sh                      # 5. créer les 505 abonnés
```
Respecter l'ordre : l'étape 3 doit précéder l'étape 4, sinon le conteneur `core` ne démarre pas.
Après toute modification du `.env` ou des fichiers `config/**/*.yaml.tpl` : refaire l'étape 3, puis
`docker compose -f core/docker-compose.yml --env-file .env up -d --force-recreate`.

## Vérifier que tout fonctionne
```bash
docker ps --format 'table {{.Names}}\t{{.Status}}'        # mongo, core, upf1, upf2 : Up
docker logs core 2>&1 | tail -n 3                         # "All nine Open5GS Core functions started."
docker exec mongo mongosh --quiet open5gs --eval 'db.subscribers.countDocuments()'    # 505
```

## Paramètres pour la partie RAN
| Élément | Valeur |
|---|---|
| AMF (N2, SCTP) | 10.10.0.10 : 38412 |
| PLMN / TAC | 999 / 70 / 1 |
| Slices | SST 2 (URLLC), SST 3 (mMTC), sans SD |
| DNN | `critical` (pool 10.45.0.0/24), `iot` (pool 10.46.0.0/22) |
| KEY / OPC, IMSI de départ | voir `.env` |

## Arrêter
```bash
docker compose -f core/docker-compose.yml --env-file .env down        # arrêt, abonnés conservés
docker compose -f core/docker-compose.yml --env-file .env down -v     # arrêt et suppression de la base
```
Après un `down -v`, refaire les étapes 4 et 5.
