# Monitoring (membre 6)
Prometheus (10.10.0.60), Grafana (.61), cAdvisor (.62), node-exporter (.63), blackbox (.64).
## Démarrer
./scripts/start-all.sh on
# la plateforme doit tourner (réseau net5g)
./monitoring/render.sh
# génère prometheus.yml depuis le .env
docker compose -f monitoring/docker-compose.yml --env-file .env up -d
## Arrêter
docker compose -f monitoring/docker-compose.yml --env-file .env down
## Tester
./monitoring/selftest.sh
# affiche OK ou KO
## Ouvrir Grafana depuis un PC (aucun port publié)
ssh -L 3000:10.10.0.61:3000 -L 9090:10.10.0.60:9090 utilisateur@IP-VM
Puis http://localhost:3000 (admin / admin) et http://localhost:9090.
## Contenu
- Dashboard « Hopital 5G - Supervision » provisionné automatiquement : état des fonctions,
alerte UPF2, UE et gNB, sessions PDU, latence / gigue / pertes URLLC (seuils 10 ms, 2 ms,
0,001 %), CPU et RAM par conteneur.
- Alerte `UPF2Down` : `up{job="upf2"} == 0` pendant 15 s (mode ON uniquement).
- Les valeurs URLLC viennent de `results/prom/*.prom` (écrits par run_urllc.sh),
lus par node-exporter (textfile collector).
