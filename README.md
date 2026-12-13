# hopital-5g - Réseau 5G privé d'un hôpital intelligent (slicing URLLC / mMTC)

Module « 5G and Beyond ». Voir `docs/ARCHITECTURE.md` pour l'architecture et les contrats.

## Démarrage rapide
```bash
git clone https://github.com/mohamedsirageeddine/hopital-5g && cd hopital-5g
./scripts/up.sh              # crée le réseau net5g puis docker compose up -d
./scripts/selftest-all.sh    # OK / KO pour chaque dossier
./scripts/down.sh
```

## Dossiers
| Dossier | Membre | Contenu |
|---|---|---|
| core/ | 2 | Cœur 5G Open5GS, UPF1, UPF2, abonnés |
| ran/ | 3 | gNB et UE (UERANSIM) |
| app-urllc/ | 4 | Slice URLLC, mesures |
| app-iot/ | 5 | Slice mMTC, analyse |
| monitoring/ | 6 | Prometheus, Grafana |
| k8s/ | 1 | Kubernetes (k3s) |
| results/ | tous | CSV de mesures, figures |
| docs/ | tous | Architecture, rapport |

## Démarrage rapide (après un clone)
```bash
git clone https://github.com/mohamedsirageeddine/hopital-5g.git && cd hopital-5g
./scripts/start-all.sh on       # réseau, images, coeur, RAN, app-urllc, test d'enregistrement (mode on = slicing)
./scripts/start-all.sh off      # mode sans slicing
./scripts/launch-ues.sh 100     # 5 UE URLLC + 100 UE mMTC (paliers 10, 50, 100, 200, 500)
./scripts/launch-ues-progressive.sh 500   # 200 UE et plus : enregistrement par lots de 50 (évite le plantage de nr-gnb)
```
Prérequis : Docker et Docker Compose v2, accès Internet, droits sudo (module SCTP). La première exécution construit l'image
UERANSIM (environ 6 minutes). Après tout redémarrage du coeur, relancer les UE avec `./scripts/launch-ues.sh`.
Les fichiers écrits dans `results/` par les conteneurs appartiennent à root : pour les supprimer, utiliser `sudo`.
