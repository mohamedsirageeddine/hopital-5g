# Partie 5 : Slice mMTC (capteurs IoT) et analyse (membre 5)

## 1. Objectif
Simuler des capteurs IoT sur la slice mMTC (DNN `iot`, 5QI 9) avec une charge croissante (10 à 500 UE), mesurer l'enregistrement, le débit, les pertes, la RAM et le CPU, avec et sans slicing, puis analyser ces résultats avec les mesures URLLC du membre 4 (voir partie 4).

## 2. Réalisation
- **Conteneur `app-iot`** : récepteur UDP (10.10.0.50, port 6000) qui compte les messages par `ue_id` (le NAT masque l'IP des UE). Deux signaux : USR1 écrit les compteurs, USR2 les remet à zéro.
- **`gen_iot.py`** : un socket par UE mMTC, lié à son interface `uesimtunX`, un message de 100 octets par seconde et par UE (20 par seconde pour S4).
- **`run_mmtc.sh` et `run_scenario.sh`** : lancent les UE, mes capteurs et, en parallèle, le `run_urllc.sh` du membre 4, puis écrivent les CSV au format du cahier. L'option `MMTC_ONLY=1` mesure seulement le mMTC sans toucher aux CSV URLLC existants.
- **`selftest.sh`**, README et manifeste Kubernetes (`app-iot/k8s/`, validé seulement sur le plan syntaxique, pas testé sur un cluster).
- **Analyse** : `analysis/merge_csv.py` (moyennes par palier) et `analysis/plots.py` (courbes).

## 3. Méthode de mesure
- Paliers : 10, 50, 100, 200 et 500 UE mMTC, plus 5 UE URLLC. Au-delà de 100 UE, les UE sont attachés par lots de 50 (`launch-ues-progressive.sh`).
- Chaque palier : 5 fenêtres de 60 s. À chaque fenêtre, le générateur tourne exactement 60 s, on attend 2 s que les derniers paquets arrivent, puis perte = (envoyés − reçus) / envoyés.
- Une première version lisait les deux compteurs à des instants différents et donnait une perte fictive de 0,485 % : la version finale ne l'a plus.
- Machine : WSL2 sous Windows, 12 vCPU, 7,6 Go de RAM. Toutes les mesures viennent de la même machine.

## 4. Résultats

### Paliers S2 (avec slicing) et S3 (sans slicing)
| UE mMTC | Pertes avec / sans (%) | Débit avec / sans (Mb/s) | RAM avec / sans (Mo) | CPU avec / sans (%) |
|---|---|---|---|---|
| 10 | 0 / 0 | 0.008 / 0.008 | 222 / 186 | 4.8 / 6.08 |
| 50 | 0 / 0 | 0.04 / 0.04 | 281 / 243 | 18.1 / 20.7 |
| 100 | 0 / 0 | 0.08 / 0.08 | 357 / 328 | 28.7 / 33.3 |
| 200 | 0 / 0 | 0.16 / 0.16 | 492 / 371 | 43.4 / 48.6 |
| 500 | 0 / 0 | 0.4 / 0.4 | 723 / 704 | 59.5 / 101 |

- Aucune perte mMTC et 100 % d'enregistrement à tous les paliers, avec et sans slicing.
- Le débit suit la charge (0,008 Mb/s pour 10 UE, 0,4 Mb/s pour 500 UE), identique dans les deux modes.
- La RAM et le CPU sont la somme des conteneurs `core`, `upf1`, `upf2`, `ran` et `app-iot` (`docker stats`) : le CPU peut dépasser 100 % car chaque cœur compte pour 100 %.

![Pertes mMTC](../../results/figures/mmtc_pertes.png)
![Débit agrégé](../../results/figures/mmtc_debit.png)

### Scénario S4 (saturation, 500 UE, 20 messages par seconde et par UE)
| Mode | Pertes moyennes | Débit moyen | Messages envoyés par fenêtre |
|---|---|---|---|
| Avec slicing | 0,001 % | 5,63 Mb/s | 420 000 à 426 000 |
| Sans slicing | 0,009 % | 5,52 Mb/s | 377 000 à 451 000 (en baisse) |

### Lecture
Sur cette machine, les deux modes donnent des résultats très proches, y compris en saturation. Ce n'est pas une preuve que le slicing est inutile : aucune ressource n'est rare sur la machine, et l'effet du slicing n'apparaît que lorsqu'un goulot existe (le guide de test prévoit un essai avec un débit limité par UPF, que nous n'avons pas réalisé).

## 5. Difficultés et limites
- **Lancement de 500 UE d'un coup** : le gNB plante (`Segmentation fault`) et l'enregistrement reste incomplet (493 UE sur 505 sans slicing). Avec le lancement par lots de 50, les 505 UE s'enregistrent à chaque essai.
- **Capteurs silencieux** : lors d'un ancien essai avec lancement direct, 3 puis 7 capteurs sur 500 ne livraient aucun message (0,6 % de perte). Non observé avec le lancement par lots ; cause non établie.
- **Coupure à 200 UE sans slicing** : au premier essai, le trafic s'est arrêté pendant les fenêtres 3 à 5 (messages envoyés, aucun reçu). Un second essai donne 0 % de perte sur les 5 fenêtres ; cause non établie. Le premier essai n'est pas versé au dépôt.
- **Charge S4 inférieure à la cible** : 500 UE × 20 messages par seconde devraient produire 600 000 messages par fenêtre, le générateur en émet 377 000 à 451 000, en baisse au fil des fenêtres. Une limite du générateur Python est possible mais non vérifiée.
- `temps_enreg_s` vaut 0 aux paliers 500 (UE attachés avant la mesure) : le temps d'attachement par lots est d'environ 4 s pour 50 UE.
- Une seule machine, un seul run par configuration, et aucun goulot de débit imposé.

## 6. Conclusion
La chaîne complète (capteurs simulés, UE, gNB, UPF, récepteur) fonctionne de 10 à 500 UE avec et sans slicing, avec des CSV reproductibles. Les pertes mMTC mesurées sont nulles ou inférieures à 0,02 %. Pour montrer l'effet de l'isolation par slicing, il faudrait imposer un goulot de débit sur les UPF et refaire S4 dans les deux modes.
