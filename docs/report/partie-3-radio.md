# Partie 3 - Radio : gNB et UE (UERANSIM)

## 1. Objectif et périmètre

Cette partie fournit la couche radio simulée de la plateforme « Hôpital intelligent » : un gNB et jusqu'à 505 terminaux (UE) UERANSIM, regroupés dans un seul conteneur `ran` (10.10.0.20). Ce conteneur est le point de départ de toutes les mesures des membres 4 (URLLC) et 5 (mMTC).

Objectifs :

- Enregistrer le gNB auprès de l'AMF du cœur Open5GS (interface N2).
- Enregistrer 5 UE URLLC (SST 2, DNN `critical`) et jusqu'à 500 UE mMTC (SST 3, DNN `iot`), avec une session PDU chacun.
- Fournir des scripts de lancement par paliers (10, 50, 100, 200, 500 UE) et d'identification des UE par slice.
- Prouver visuellement le slicing (captures N2, N3, N4) en mode avec slicing (ON) et sans slicing (OFF).

Hors périmètre à ce stade : publication de l'image sur ghcr.io et manifeste Kubernetes (reportés). L'image est construite localement par chaque membre.

## 2. Architecture et choix techniques

**Conteneur unique.** Le gNB et tous les UE tournent dans le conteneur `ran`. Les UE sont des threads d'un même processus `nr-ue`, ce qui limite la consommation de mémoire. Le conteneur est construit sur `ubuntu:22.04`, avec UERANSIM v3.2.6 compilé dans un premier étage (multi-stage), puis les outils requis par les membres 4 et 5 (`iperf3`, `jq`, `bc`, `python3`, `iproute2`, `tcpdump`, `envsubst`).

**Configuration par variables.** Les fichiers `gnb.yaml.tpl`, `ue-urllc.yaml.tpl` et `ue-mmtc.yaml.tpl` sont rendus avec `envsubst` à partir du `.env` commun. Aucune IP ni clé n'est écrite en dur. Les valeurs reprennent exactement celles du cœur :

| Paramètre | Valeur |
|---|---|
| PLMN | 999 / 70 |
| TAC | 1 |
| Slice URLLC | SST 2, DNN `critical`, pool 10.45.0.0/24 |
| Slice mMTC | SST 3, DNN `iot`, pool 10.46.0.0/22 |
| AMF (NGAP) | 10.10.0.10:38412 |
| IMSI URLLC | 999700000000001 à ...005 |
| IMSI mMTC | 999700000001001 à ...001500 |

**Mode avec / sans slicing.** Le RAN ne change pas entre les deux modes : mêmes SST, mêmes DNN. La différence est entièrement côté cœur (en mode OFF, les deux DNN sont servis par UPF1 et tous les abonnés ont le 5QI 9). Le RAN identifie la slice d'un UE par son pool d'adresses (10.45.x = URLLC, 10.46.x = mMTC), ce qui reste valable dans les deux modes.

**Scripts fournis** (dans le conteneur) :

| Script | Rôle |
|---|---|
| `launch_ues.sh <N_mmtc> [N_urllc]` | Démarre le gNB s'il est absent, lance d'abord les UE URLLC puis les UE mMTC. Affiche `REG voulus=.. enregistres=.. duree_s=..` |
| `stop_ues.sh` | Arrête les UE et attend la disparition de toutes les interfaces `uesimtunX` |
| `list_ues.sh` | Affiche `interface,IP,slice` pour chaque UE |

Les UE URLLC sont lancés en premier et leurs interfaces attendues avant de lancer les mMTC : `uesimtun0` à `uesimtun4` sont donc toujours l'URLLC. Les autres membres doivent néanmoins passer par `list_ues.sh`.

**Conteneur et hôte.** Le conteneur nécessite `NET_ADMIN`, `/dev/net/tun`, `ulimits.nofile` à 65536 et `init: true` (évite les processus zombies lors des arrêts répétés de centaines d'UE). Le module noyau `sctp` doit être chargé sur l'hôte, car les conteneurs partagent son noyau.

## 3. Mise en oeuvre (commandes clés)

Préparation de l'hôte :

```bash
sudo modprobe sctp
echo sctp | sudo tee /etc/modules-load.d/sctp.conf
ls -l /dev/net/tun
```

Construction et démarrage (après le cœur et la création des 505 abonnés) :

```bash
docker compose -f ran/docker-compose.yml --env-file .env up -d --build
./ran/selftest.sh
```

Lancement par paliers et identification des UE :

```bash
docker exec ran launch_ues.sh 10      # 5 URLLC + 10 mMTC
docker exec ran list_ues.sh
docker exec ran stop_ues.sh
docker exec ran launch_ues.sh 500     # 505 UE
```

Utilisation de `nr-binder` (fait passer un programme par le tunnel d'un UE) :

```bash
IP=$(docker exec ran list_ues.sh | grep urllc | head -1 | cut -d, -f2)
docker exec ran nr-binder "$IP" iperf3 -c 10.10.0.40 -u -b 1M -t 3
docker exec ran ping -c 5 -I uesimtun0 10.10.0.10    # ping : option -I, pas nr-binder
```

Capture N2 / N3 / N4 sur le bridge `br5g` :

```bash
sudo tcpdump -i br5g -w ~/n2n3n4.pcap 'sctp or udp port 2152 or udp port 8805' &
docker exec ran launch_ues.sh 10
# trafic URLLC puis mMTC, puis :
sudo pkill -INT tcpdump
```

Auto-test du module : `./ran/selftest.sh` (vérifie conteneur, binaires UERANSIM, outils, enregistrement de 5+5 UE, répartition par slice et ping à travers le tunnel 5G).

## 4. Résultats et captures

### 4.1 Enregistrement du gNB et des UE

- NG Setup réussi : `NG Setup procedure is successful` côté gNB, `gNB-N2 accepted [10.10.0.20]` côté AMF.
- Enregistrement UE et session PDU réussis pour les deux slices : URLLC sur 10.45.0.x (UPF1), mMTC sur 10.46.x.x.
- Le message `Authentication Failure due to SQN out of range` au premier attachement est la resynchronisation normale de la séquence d'authentification, suivie d'une seconde demande qui aboutit.

### 4.2 Montée en charge (mode avec slicing)

| UE lancés (URLLC + mMTC) | Enregistrés | Durée |
|---|---|---|
| 55 (5 + 50) | 55 | 4 s |
| 105 (5 + 100) | 105 | 5 s |
| 205 (5 + 200) | 205 | 8 s |
| 505 (5 + 500) | 505 | 22 s |

Pour le palier de 505 UE, aucune adresse IP n'est en doublon et le cœur contient bien 505 abonnés. La durée est très inférieure au délai maximal fixé à 120 s (`UE_LAUNCH_TIMEOUT_S`). En mode sans slicing, le palier de 505 UE est aussi enregistré en 23 s.

### 4.3 Ressources du conteneur `ran`

| Mesure | Au repos | Pendant le lancement de 500 UE |
|---|---|---|
| Mémoire | 25,7 Mo | 243,7 Mo (environ 0,4 Mo par UE) |
| CPU | 13,8 % | 160,8 % (plus d'un coeur) |
| Processus / threads (PIDs) | 16 | 3662 |
| `ulimit -n` | 65536 | 65536 |

L'hôte dispose de 30,9 Go de mémoire : la RAM n'est pas un facteur limitant. Le relevé a été fait 15 s après le début du lancement, soit proche de la fin des enregistrements (22 s), mais ce n'est pas un maximum garanti.

### 4.4 Trafic à travers la 5G

| Test | Résultat |
|---|---|
| Ping via `uesimtun0` vers le cœur | 3/3 à 5/5 réponses, TTL 63, 0,5 à 4 ms |
| Même ping sans passer par le tunnel | TTL 64, environ 0,1 ms (trafic hors 5G) |
| iperf3 UDP 1 Mb/s pendant 3 s via `nr-binder` | 0/279 datagrammes perdus, gigue 0,145 ms |

Le TTL 63 (un routeur de moins) et la latence plus élevée prouvent que le trafic traverse bien l'UPF. Le test Python avec `nr-binder` confirme l'adresse source de l'UE (10.45.0.x), contre 10.10.0.20 sans `nr-binder`.

### 4.5 Captures Wireshark (mode avec slicing)

Capture de 56 Ko sur le bridge `br5g`, 10 UE lancés, 5 pings URLLC et 5 pings mMTC.

| Interface | Constat | Fichier |
|---|---|---|
| N2 (NGAP / SCTP 38412) | Association SCTP, NGSetupRequest / Response, InitialUEMessage, PDUSessionResourceSetupRequest | `docs/images/wireshark/n2_ngap.png` |
| N3 (GTP-U, UDP 2152) | 5 paquets vers UPF1 (10.10.0.11, URLLC) et 5 vers UPF2 (10.10.0.12, mMTC) | `docs/images/wireshark/n3_gtp_upf1_upf2.png` |
| N4 (PFCP, UDP 8805) | 138 paquets : Association Setup de chaque UPF (UPF redémarrés pendant la capture), puis Session Establishment | `docs/images/wireshark/n4_pfcp.png` |

La séparation du trafic N3 entre deux destinations distinctes est la preuve visuelle du slicing.

### 4.6 Validation du mode sans slicing (OFF)

Après la mise en place du mode OFF par le membre 2 (deux DNN servis par UPF1, UPF2 arrêté, 5QI 9 pour tous), le RAN a été testé sans aucune modification.

| Test | Résultat |
|---|---|
| `selftest.sh` | Tous les contrôles OK |
| 500 UE | 505/505 enregistrés en 23 s ; 5 URLLC et 500 mMTC |
| Pings | 5/5 URLLC (10.45.0.3) et 5/5 mMTC (10.46.0.2), 0 % de perte |
| N3 vers UPF1 (10.10.0.11) | 10 paquets |
| N3 vers UPF2 (10.10.0.12) | 0 paquet |

Contraste avec le mode ON (5 et 5) : en mode OFF, tout le trafic passe par UPF1. La capture annotée correspondante est `docs/images/wireshark/n3_off_mode_upf1_only.png`.

Le 5QI appliqué ne peut pas être observé depuis le RAN : sa vérification relève du cœur (membre 2).

## 5. Problèmes rencontrés et solutions

| Problème | Cause | Solution |
|---|---|---|
| `nr-binder: executable file not found` | Le script `nr-binder` est copié sans le bit d'exécution | `chmod +x` ajouté dans le Dockerfile |
| `nr-binder` : `LD_PRELOAD ... cannot be preloaded` : le trafic ne passait pas par la 5G (TTL 64, 0,08 ms) | Le script utilise le chemin relatif `./libdevbnd.so`, valable seulement depuis `/opt/ueransim` | `sed` dans le Dockerfile pour mettre le chemin absolu `/opt/ueransim/libdevbnd.so` |
| `nr-binder uesimtun0 ...` ne convient pas | `nr-binder` attend l'adresse IP de l'UE, pas le nom de l'interface (contrairement au guide) | Récupérer l'IP avec `list_ues.sh` |
| `SyntaxError` avec `nr-binder python3 -c "..."` | `nr-binder` transmet `$@` sans guillemets : les arguments sont coupés aux espaces | Utiliser des arguments simples ou un fichier de script |
| `ping` via `nr-binder` ne traverse pas la 5G | `ping` (capabilities) ignore `LD_PRELOAD` | Utiliser `ping -I <interface>` |
| Les IP des UE changent d'un lancement à l'autre | Le SMF ne réattribue pas immédiatement les adresses | Ne jamais écrire d'IP en dur : passer par `list_ues.sh` |
| `launch_ues.sh : unexpected EOF` | Script tronqué au collage dans le terminal | Réécriture plus simple, vérification par `bash -n`, édition avec `nano` |
| Interfaces `uesimtunX` encore présentes après `stop_ues.sh` (47, puis 377) | Le noyau supprime les interfaces progressivement | `stop_ues.sh` attend la disparition complète (jusqu'à 60 s) |
| Compose du ran refusé avec `depends_on: service_healthy` | Le cœur est dans un autre fichier compose et sans healthcheck | `depends_on` retiré : l'ordre est géré par le membre 1 à la fusion |
| Capture refusée (`Permission denied`) | Fichier `.pcap` créé dans `/tmp` par l'utilisateur `tcpdump` | Écrire la capture dans le dossier personnel |
| Association PFCP absente de la capture | Elle a lieu au démarrage du cœur, avant la capture | Redémarrer les UPF pendant la capture |

## 6. Limites et améliorations

- **Simulation logicielle.** UERANSIM ne simule pas la couche physique : latence et gigue mesurées dépendent surtout de la charge CPU de l'hôte, de l'ordonnancement du noyau et du NAT dans l'UPF, pas d'une vraie interface radio.
- **Épuisement du pool d'adresses.** Le SMF ne réutilise pas tout de suite les adresses : après plusieurs cycles de 500 UE, le pool mMTC (10.46.0.0/22, environ 1020 adresses) peut s'épuiser. Il faut alors redémarrer le cœur et les UPF entre deux scénarios.
- **Bascule ON / OFF.** Les sessions PDU sont perdues quand les UPF redémarrent : après chaque bascule, relancer `stop_ues.sh` puis `launch_ues.sh`.
- **Contraintes de `nr-binder`.** Pas d'argument avec espaces, IP au lieu du nom d'interface, et `ping` non pris en charge. Ces points modifient les scripts du guide pour les membres 4 et 5.
- **Mémoire de l'hôte.** Les 500 UE consomment environ 244 Mo ; ce n'est pas limitant ici, mais le nombre de threads (environ 3660) doit rester compatible avec les limites de processus de la machine.
- **Non réalisé à ce stade.** Publication de l'image sur ghcr.io (chaque membre construit l'image localement) et manifeste Kubernetes `ran/k8s/`. Pour Kubernetes, il faudra prévoir `NET_ADMIN`, `/dev/net/tun`, l'adresse du pod fournie au gNB, le module `sctp` sur le noeud et le relèvement de la limite de fichiers ouverts (Kubernetes n'a pas d'option `ulimits`).
- **Vérification du 5QI.** Elle ne peut pas se faire depuis le RAN et reste à confirmer côté cœur.