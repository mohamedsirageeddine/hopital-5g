# Architecture et contrats

## Plan d'adressage (réseau Docker net5g, 10.10.0.0/24)
| Conteneur | IP | Membre |
|---|---|---|
| hôte (bridge br5g) | 10.10.0.1 | 1 |
| mongo | 10.10.0.9 | 2 |
| core (AMF, SMF, NSSF...) | 10.10.0.10 | 2 |
| upf1 (URLLC) | 10.10.0.11 | 2 |
| upf2 (mMTC) | 10.10.0.12 | 2 |
| ran (gNB + UE) | 10.10.0.20 | 3 |
| app-urllc | 10.10.0.40 | 4 |
| app-iot | 10.10.0.50 | 5 |
| prometheus / grafana / cadvisor / node-exporter / blackbox | 10.10.0.60 à .64 | 6 |

## Format CSV commun
URLLC : scenario,slicing,n_mmtc,run,timestamp,latence_moy_ms,latence_max_ms,gigue_ms,perte_pct,debit_mbps
mMTC  : scenario,slicing,n_ue,run,timestamp,enregistres,taux_reussite_pct,temps_enreg_s,debit_agrege_mbps,perte_pct,ram_mo,cpu_pct

## Scénarios (à confirmer par le membre 1)
S1 référence URLLC seul, avec slicing | S2 avec slicing + paliers mMTC | S3 sans slicing + paliers mMTC
S4 saturation mMTC (avec et sans slicing) | S5 panne de UPF2 (URLLC non touché)
