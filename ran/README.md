# ran : gNB et UE (UERANSIM v3.2.6) - membre 3

Conteneur `ran` (10.10.0.20). Il simule l'antenne 5G et les terminaux, et sert
de point de départ aux mesures des membres 4 et 5.

## Démarrer / arrêter
    docker compose -f ran/docker-compose.yml --env-file .env up -d --build
    docker compose -f ran/docker-compose.yml --env-file .env down

Prérequis hôte : `sudo modprobe sctp` et `/dev/net/tun`. Le cœur doit être démarré
et contenir les 505 abonnés.

## Scripts (dans le conteneur)
| Script | Rôle |
|---|---|
| `launch_ues.sh <N_mmtc> [N_urllc]` | Lance le gNB (si absent), 5 UE URLLC puis N UE mMTC. Dernière ligne : `REG voulus=.. enregistres=.. duree_s=..` |
| `stop_ues.sh` | Arrête les UE et attend la suppression des `uesimtunX` |
| `list_ues.sh` | `interface,IP,slice` (10.45.x = urllc, 10.46.x = mmtc) |

## Règles pour les membres 4 et 5
- Les UE URLLC sont `uesimtun0..4`, mais toujours passer par `list_ues.sh`.
- Les adresses IP des UE changent à chaque lancement : ne jamais les écrire en dur.
- `nr-binder` prend l'IP de l'UE (pas le nom de l'interface), et ne gère pas les
  arguments contenant des espaces ou des guillemets : utiliser un fichier de script.
- `ping` ignore `nr-binder` : utiliser `ping -I <interface>`.
- `gen_iot.py` utilise `SO_BINDTODEVICE` et n'a pas besoin de `nr-binder`.
- Entre deux cycles de 500 UE, redémarrer le cœur et les UPF si le pool IP s'épuise.

## Résultats mesurés
| UE | Enregistrés | Durée |
|---|---|---|
| 55 | 55 | 4 s |
| 105 | 105 | 5 s |
| 205 | 205 | 8 s |
| 505 | 505 | 22 s |

Pour 500 UE mMTC : RAM ~244 Mo (25 Mo au repos), CPU ~160 % pendant le lancement,
~3660 threads, `ulimit -n` = 65536.

## Test
    ./ran/selftest.sh
