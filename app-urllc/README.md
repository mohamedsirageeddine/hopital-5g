# Slice URLLC - Soins critiques

## Responsable

Membre 4 - Projet Hôpital intelligent 5G privée.

## Objectif

Simuler les communications médicales critiques
et mesurer les performances de la slice URLLC
avec et sans network slicing.

## Objectifs QoS

- Latence moyenne RTT < 10 ms
- Gigue UDP < 2 ms
- Pertes UDP < 0.001 %
- 5 répétitions par condition
- Minimum 100000 paquets cumulés

## Architecture

UE URLLC -> gNB UERANSIM -> UPF1 -> app-urllc

Les paramètres réseau sont fournis par le .env.

## Services

| Service | Port | Profil |
|---|---|---|
| ECG / SpO2 | 5201 | UDP 100 kb/s |
| Robot médical | 5202 | UDP 5 Mb/s |
| Test supplémentaire | 5203 | iperf3 |
| Alarmes | ICMP | Ping |

## Contenu du dossier

- Dockerfile : image Alpine avec iperf3.
- entrypoint.sh : démarrage des trois serveurs.
- docker-compose.yml : configuration Docker.
- selftest.sh : validation fonctionnelle.
- scripts/run_urllc.sh : mesures et export CSV.
- k8s/ : manifestes Kubernetes à compléter.

## Démarrage de la plateforme

Depuis la racine du dépôt :

    ./scripts/start-all.sh on

Mode sans slicing :

    ./scripts/start-all.sh off

## Démarrage des UE

Exemple avec 10 UE mMTC et 5 UE URLLC :

    ./scripts/launch-ues.sh 10

Vérifier les interfaces :

    docker exec ran list_ues.sh

Ne pas lancer de mesures si le nombre
d'interfaces ne correspond pas au palier demandé.

## Test fonctionnel

Après le lancement des UE :

    ./app-urllc/selftest.sh

Le selftest vérifie :

- Conteneur app-urllc actif.
- Trois ports iperf3 disponibles.
- Processus gNB actif.
- Présence des cinq UE URLLC.
- Connectivité via le tunnel.
- Adresse IP source de l'UE.
- Absence de pertes UDP sur un test court.

Le selftest ne constitue pas une validation QoS.

## Scénarios

| Scénario | Mode | Description |
|---|---|---|
| S1 | ON | URLLC seul |
| S2 | ON | URLLC avec trafic mMTC |
| S3 | OFF | Comparaison sans slicing |
| S4 | ON/OFF | Saturation mMTC |
| S5 | ON | Panne UPF2 |

Les paliers mMTC sont 10, 50, 100, 200 et 500.

## Exécution des mesures

Syntaxe :

    docker exec ran /scripts/urllc/run_urllc.sh SCENARIO MODE N RUNS FIRST

Exemple S2 avec 10 UE mMTC :

    docker exec ran /scripts/urllc/run_urllc.sh S2 on 10 5

Exemple S3 avec 10 UE mMTC :

    docker exec ran /scripts/urllc/run_urllc.sh S3 off 10 5

Le trafic IoT doit être actif pour valider
les scénarios sous charge S2, S3 et S4.

## Résultats

Les fichiers CSV sont enregistrés dans :

    results/urllc/

Les résultats bruts sont enregistrés dans :

    results/urllc/raw/

Les métriques Prometheus sont enregistrées dans :

    results/prom/urllc.prom

Format CSV :

    scenario,slicing,n_mmtc,run,timestamp,latence_moy_ms,latence_max_ms,gigue_ms,perte_pct,debit_mbps

## Métriques

- Latence : RTT mesuré par ping.
- Gigue : maximum des gigues ECG et robot.
- Pertes : maximum des pertes ECG et robot.
- Débit : débit émis du flux robot.

## Arrêt

Arrêter les UE :

    docker exec ran stop_ues.sh

Arrêter uniquement app-urllc :

    docker compose -f app-urllc/docker-compose.yml --env-file .env down

## État des validations

- Conteneur URLLC : fonctionnel.
- Tunnel 5G : fonctionnel.
- Selftest en mode OFF : réussi.
- S1 : mesuré, pertes non conformes sur plusieurs runs.
- S2 : mesures préliminaires de 10 à 200 UE.
- Palier 500 : crash nr-gnb à diagnostiquer.
- S3, S4 et S5 : validation restante.
- Kubernetes : à compléter.

## Limites

UERANSIM simule le réseau radio par logiciel.
Les résultats dépendent des ressources CPU/RAM,
de la virtualisation et de la charge de la VM.

Les mesures sans trafic IoT actif sont considérées
comme préliminaires.

Un taux de perte observé nul ne garantit pas
une fiabilité absolue du réseau.
