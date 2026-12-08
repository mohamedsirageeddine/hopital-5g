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

## Validation du scénario S5

Date : 7 décembre 2026.

Configuration :
- Network slicing ON.
- 5 UE URLLC.
- 100 UE mMTC.
- 3 répétitions.

Résultats :
- Latence moyenne RTT : 3.102 ms.
- Latence maximale observée : 233.624 ms.
- Gigue moyenne : 0.551 ms.
- Pertes ECG : 0 %.
- Pertes robot : 0 %.
- Pertes ICMP : 0 %.
- Paquets ECG : 64455.
- Paquets robot : 103125.
- Paquets ICMP : 3000.

Chronologie UTC :
- 09:39:02 : arrêt UPF2.
- 09:39:28 : redémarrage UPF2.
- 09:39:35 : 100 sessions mMTC rétablies.

Durée de la panne : environ 26 secondes.
Rétablissement après redémarrage : environ 7 secondes.
Durée totale : environ 33 secondes.

Conclusion :
Les flux URLLC testés restent opérationnels pendant
la panne UPF2. Aucune perte UDP ou ICMP observée.
Les 100 sessions mMTC sont rétablies sans relancement
manuel des UE.

Limites :
- Pics de latence supérieurs à 10 ms.
- Erreurs HTTP 504 PCF/SCP observées.
- Nombre de paquets ECG inférieur à 100000.
- Rétablissement applicatif IoT non vérifié.

Fichier de résultats :
results/urllc/S5_on_100.csv

## Analyse et graphiques

Installer les dépendances :

    sudo apt-get install python3-matplotlib

Générer les graphiques :

    python3 app-urllc/scripts/plot_results.py

Les figures sont disponibles dans app-urllc/figures/.

## Etat des expériences

- S1 : terminé.
- S2 ON : cinq paliers terminés.
- S3 OFF : 10, 50, 100 et 200 UE terminés.
- S3 OFF 500 : reproduction demandée au membre 5.
- S4 ON : terminé, objectifs partiellement non respectés.
- S4 OFF : reproduction demandée au membre 5.
- S5 : test fonctionnel de résilience terminé.

## Rapport scientifique

Voir docs/report/partie-4-slice-urllc.md.

Les échecs expérimentaux sont documentés et aucune
mesure manquante n'est remplacée par une valeur fictive.

## Déploiement Kubernetes

### Construction et chargement de l'image

    docker build -t hopital5g-urllc:test ./app-urllc
    minikube image load hopital5g-urllc:test

### Déploiement

    minikube kubectl -- create namespace 5g-hopital --dry-run=client -o yaml | minikube kubectl -- apply -f -

    minikube kubectl -- apply -k app-urllc -n 5g-hopital

### Vérification

    minikube kubectl -- rollout status deployment/app-urllc -n 5g-hopital

    minikube kubectl -- get pods,svc -n 5g-hopital

### Tests UDP

    minikube kubectl -- exec -n 5g-hopital deployment/app-urllc -- iperf3 -c app-urllc -p 5201 -u -b 100K -l 32 -t 5

    minikube kubectl -- exec -n 5g-hopital deployment/app-urllc -- iperf3 -c app-urllc -p 5202 -u -b 5M -l 1000 -t 5

### Résultats validés

- Trois noeuds Kubernetes Ready.
- Pod app-urllc Running 1/1.
- Trois serveurs iperf3 opérationnels.
- ECG : 99 kbit/s, gigue 0.077 ms, perte 0 %.
- Robot : 4.94 Mbit/s, gigue 4.442 ms, perte 0 %.

La validation applicative est réussie.
La gigue du robot dépasse néanmoins 2 ms.
L'intégration complète avec le coeur 5G et le RAN
reste à vérifier.

