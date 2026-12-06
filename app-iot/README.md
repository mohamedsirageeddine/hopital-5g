# app-iot (membre 5) : slice mMTC, capteurs IoT et analyse

## Démarrer (depuis la racine du dépôt)
    docker compose -f app-iot/docker-compose.yml --env-file .env up -d --build

## Arrêter
    docker compose -f app-iot/docker-compose.yml --env-file .env down

## Tester
    ./app-iot/selftest.sh     # affiche OK ou KO

## Contenu
- receiver.py : récepteur UDP (port 6000), un compteur par ue_id.
  Signaux : USR1 = écrire /tmp/iot_stats.json, USR2 = remise à zéro
  (docker kill -s USR1 app-iot).
- scripts/gen_iot.py : générateur de capteurs (un socket par UE sur uesimtunX).
  Mode test sans 5G : IOT_FAKE_UES=20.
