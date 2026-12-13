# Mesures du membre 1 (VM 8 vCPU, 11 Go de RAM)

Ces CSV ne remplacent pas ceux de `results/urllc/` : ils viennent d'une autre machine, avec les conditions ci-dessous.

## S4 avec goulot de débit imposé (500 UE mMTC, forte charge)
Goulot posé sur chaque UPF actif par `./scripts/upf-limit.sh set 12mbit` (`tc tbf`, rate 12 Mbit, burst 32 kbit, latency 50 ms).
| Fichier | Mode | Latence moy. | Gigue moy. | Pertes URLLC |
|---|---|---|---|---|
| S4_on_500_limite12.csv | slicing ON | 0,89 ms | 0,14 ms | 0 % |
| S4_off_500_limite12.csv | slicing OFF | 104,4 ms | 0,60 ms | 48,2 % |
| S4_off_500_limite12_rep2.csv | slicing OFF (2e répétition) | 104,5 ms | 0,55 ms | 47,6 % |

La latence de 104 ms correspond à la file d'attente du filtre (2 x 50 ms dans les deux sens), pas à une latence 5G intrinsèque.
Seul un débit (12 Mb/s) a été testé. L'effet vient de la séparation des chemins sur deux UPF, pas d'une priorité 5QI.

## Comparaison ON/OFF alternée à 100 UE (même séance, 2 passages de 5 runs)
Dossier `alterne_100ue/` (rep1, rep2 : S2 = ON, S3 = OFF) : latence moyenne de 0,56 à 0,59 ms et gigue de 0,13 à 0,15 ms dans les deux modes ;
pertes sporadiques (un run sur cinq) dans les deux modes.
