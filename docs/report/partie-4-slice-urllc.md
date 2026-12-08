# Partie 4 - Slice URLLC

**Responsable : Chaimae Maamou**

## 1. Objectif et périmètre

Le module URLLC (Ultra-Reliable Low-Latency
Communications) assure la simulation des communications
critiques dans le contexte d'un hôpital intelligent 5G.

Deux applications médicales sont simulées :

- Transmission des données ECG.
- Communication avec un robot chirurgical.

Les objectifs expérimentaux sont :

- Latence inférieure à 10 ms.
- Gigue inférieure à 2 ms.
- Taux de perte inférieur à 0,001 %.
- Maintien de la communication critique sous charge mMTC.

## 2. Architecture et choix techniques

La plateforme repose sur Open5GS, UERANSIM et Docker.

Cinq UE URLLC sont configurés dans le réseau.

Le conteneur app-urllc héberge trois serveurs iperf3 :

| Port | Fonction |
|---|---|
| 5201 | Flux ECG |
| 5202 | Flux robot |
| 5203 | Flux supplémentaire |

Le flux ECG utilise UDP à 100 kbit/s avec des
datagrammes de 32 octets.

Le flux robot utilise UDP à 5 Mbit/s avec des
datagrammes de 1000 octets.

Chaque répétition mesure simultanément les deux flux
UDP pendant 55 secondes et effectue 1000 requêtes ICMP.

En mode ON, les trafics URLLC et mMTC utilisent
des UPF distincts.

En mode OFF, ils partagent UPF1.

La latence mesurée correspond au RTT et non à une
latence unidirectionnelle.

## 3. Mise en oeuvre (commandes clés)

Démarrage de la plateforme :

    ./scripts/start-all.sh on
    ./scripts/launch-ues.sh 0
    ./app-urllc/selftest.sh

Scénario de référence :

    docker exec ran /scripts/urllc/run_urllc.sh S1 on 0 5

Exemple de scénario avec trafic IoT actif :

    ./app-urllc/scripts/run_with_iot.sh S2 on 100

Conservation des UE enregistrés progressivement :

    KEEP_UES=1 ./app-urllc/scripts/run_with_iot.sh S2 on 500

Génération des graphiques :

    python3 app-urllc/scripts/plot_results.py

Les résultats sont enregistrés au format CSV dans
results/urllc/.

Les métriques du dernier run sont également exportées
au format Prometheus.

## 4. Résultats et captures

Les mesures ont été réalisées le 7 décembre 2026.

Douze configurations sur quatorze ont produit des
résultats exploitables, soit 58 répétitions.

| Scenario | Mode | mMTC | Runs | RTT moy. ms | RTT max ms | Gigue ms | Perte % |
|---|---|---:|---:|---:|---:|---:|---:|
| S1 | ON | 0 | 5 | 1.839 | 78.152 | 0.2887 | 0 |
| S2 | ON | 10 | 5 | 1.999 | 119.394 | 0.2528 | 0 |
| S2 | ON | 50 | 5 | 1.863 | 148.535 | 0.2494 | 0 |
| S2 | ON | 100 | 5 | 0.720 | 67.827 | 0.0746 | 0 |
| S2 | ON | 200 | 5 | 1.053 | 89.568 | 0.0846 | 0 |
| S2 | ON | 500 | 5 | 1.748 | 167.839 | 0.2181 | 0 |
| S3 | OFF | 10 | 5 | 0.703 | 43.753 | 0.0794 | 0 |
| S3 | OFF | 50 | 5 | 0.725 | 7.680 | 0.0820 | 0 |
| S3 | OFF | 100 | 5 | 3.679 | 1212.486 | 0.1115 | 0.273455 |
| S3 | OFF | 200 | 5 | 1.938 | 61.845 | 0.3011 | 0 |
| S3 | OFF | 500 | - | - | - | - | - |
| S4 | ON | 500 | 5 | 54.357 | 2010.511 | 1.3995 | 0.311149 |
| S4 | OFF | 500 | - | - | - | - | - |
| S5 | ON | 100 | 3 | 3.102 | 233.624 | 0.5515 | 0 |

Le débit robot mesuré côté émetteur est proche de
5 Mbit/s dans toutes les configurations terminées.
Il ne constitue pas une garantie du débit reçu.

Les valeurs de gigue et de perte correspondent
aux moyennes des maxima des deux flux UDP par run.

### 4.1 Scénario S1

Le scénario de référence présente un RTT moyen de
1,839 ms et aucune perte UDP observée.

La latence maximale atteint toutefois 78,152 ms,
ce qui révèle des dépassements ponctuels de l'objectif.

### 4.2 Scénario S2 - Slicing ON

Les cinq paliers de charge ont été réalisés.

Le RTT moyen reste inférieur à 2 ms pour tous
les paliers, avec une gigue moyenne inférieure à 2 ms.

Aucune perte UDP n'a été observée pendant les
25 répétitions.

À 500 UE mMTC, le RTT moyen atteint 1,748 ms.

### 4.3 Scénario S3 - Slicing OFF

Les paliers 10, 50, 100 et 200 UE sont terminés.

À 100 UE, le RTT moyen est de 3,679 ms et le
maximum atteint 1212,486 ms.

La perte UDP moyenne atteint 0,273455 %.

Ces observations suggèrent un avantage du slicing ON
à certains paliers, sans permettre d'établir
une causalité certaine.

Le palier 500 UE n'a pas été validé sur la VM
utilisée par le membre 4.

### 4.4 Scénario S4 - Forte charge

Le scénario ON a été réalisé avec 500 UE mMTC
et une période d'émission IoT configurée à 50 ms.

Le RTT moyen atteint 54,357 ms et le taux moyen
de perte UDP atteint 0,311149 %.

Les objectifs de latence moyenne et de fiabilité
ne sont donc pas respectés.

Les résultats montrent que le slicing ne suffit pas à garantir les objectifs sous forte charge. La contention des ressources partagées constitue une hypothèse explicative.

La configuration OFF reste à reproduire.

### 4.5 Scénario S5 - Résilience

Une panne d'UPF2 a été provoquée pendant une
mesure URLLC.

Trois répétitions ont été réalisées avec 100 UE mMTC.

Aucune perte UDP URLLC n'a été observée.

Le RTT moyen est de 3,102 ms.

UPF2 a été indisponible environ 26 secondes.
Le rétablissement des sessions a été observé
environ 7 secondes après son redémarrage.

La reprise applicative IoT n'a pas été vérifiée.

### 4.6 Graphiques

Les quatre graphiques comparent les scenarios S2 et S3 sous charge IoT normale. Les points manquants ne sont pas interpolés.

![Latence](../../app-urllc/figures/latence.png)

![Gigue](../../app-urllc/figures/gigue.png)

![Pertes](../../app-urllc/figures/pertes.png)

![Debit](../../app-urllc/figures/debit.png)


### 4.7 Validation Kubernetes

Le module app-urllc a été déployé avec succès
sur Minikube le 8 décembre 2026.

L'environnement comprend :

- Kubernetes v1.37.0.
- Minikube v1.39.0.
- Un noeud control-plane et deux workers.
- Runtime containerd.
- Namespace 5g-hopital.
- Image hopital5g-urllc:test.

Les trois noeuds sont Ready.

Le Deployment dispose d'une réplique disponible.
Le pod est Running, Ready 1/1, sans redémarrage.

Le Service ClusterIP expose les ports 5201,
5202 et 5203 en TCP et UDP.

#### Tests fonctionnels UDP

Deux tests de cinq secondes ont été réalisés
depuis le pod vers son propre Service Kubernetes.

| Flux | Débit reçu | Gigue | Pertes | Datagrammes |
|---|---:|---:|---:|---:|
| ECG | 99 kbit/s | 0.077 ms | 0 % | 1940 |
| Robot | 4.94 Mbit/s | 4.442 ms | 0 % | 3111 |

Les deux flux fonctionnent sans perte observée.

Cependant, la gigue du flux robot dépasse
l'objectif de 2 ms.

Cette validation concerne uniquement le
fonctionnement applicatif Kubernetes.

Elle ne valide pas les performances URLLC
de bout en bout via Open5GS et UERANSIM.


## 5. Problèmes rencontrés et solutions

### Instabilité à grande échelle

Le lancement direct de 500 UE a présenté des
instabilités du gNB.

Une méthode d'enregistrement progressif par lots
de 50 UE a permis de réaliser S2 ON et S4 ON.

### Première tentative OFF

Les 505 interfaces UE étaient présentes, mais
le compteur UPF1 indiquait 499 sessions.

Les cinq UE URLLC présentaient 100 % de pertes ICMP.

Des anciennes règles de routage étaient également
présentes après plusieurs relancements.

### Deuxième tentative OFF

Après redémarrage, les paliers 200, 250, 300 et
350 UE ont été validés pour la connectivité.

Le gNB s'est arrêté pendant l'ajout du lot
350 vers 400 UE.

Les compteurs cgroup ne signalent ni dépassement
de la limite PID ni destruction OOM.

La cause exacte n'est pas établie.

Les deux scénarios restants ont été transmis
au membre 5 pour reproduction indépendante.

## 6. Limites et améliorations

- UERANSIM constitue une simulation logicielle.
- Les résultats ne constituent pas une validation
  clinique ou une garantie URLLC en production.
- Le RTT ne représente pas la latence unidirectionnelle.
- Des dépassements ponctuels de 10 ms sont observés,
  même lorsque la moyenne respecte l'objectif.
- L'absence de perte observée ne démontre pas
  une fiabilité absolue.
- S5 comporte trois répétitions et environ 64455
  datagrammes ECG émis, sous le seuil de 100000.
- Les scénarios OFF à 500 UE restent non validés.
- Les essais sont séquentiels et sensibles aux
  conditions de la VM.
- Le déploiement applicatif Kubernetes est validé.
- L'intégration 5G de bout en bout sous Kubernetes reste à vérifier.

Les améliorations proposées sont la stabilisation
du RAN, la reproduction sur une autre VM,
l'analyse des ressources partagées et la mesure
des percentiles de latence P95 et P99.

## Conclusion

Le module URLLC est opérationnel sous Docker pour
les configurations expérimentales terminées.

Le slicing améliore certains résultats sous charge
mMTC, mais ne garantit pas systématiquement les
objectifs de latence et de fiabilité.

Les résultats manquants devront être intégrés
après reproduction des expériences bloquées.
