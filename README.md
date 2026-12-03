# hopital-5g - Réseau 5G privé d'un hôpital intelligent (slicing URLLC / mMTC)

Module « 5G and Beyond ». Voir `docs/ARCHITECTURE.md` pour l'architecture et les contrats.

## Démarrage rapide
```bash
git clone <url> && cd hopital-5g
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
