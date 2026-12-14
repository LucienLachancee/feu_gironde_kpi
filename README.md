# Feux de forêt en Gironde — pipeline décisionnel

Projet G14 · modules UE01.A (*Modélisation et pipelines de données*) et UE01.B (*Indicateurs de pilotage*).

Après l'incendie de Saumos (Gironde, juillet 2026 : environ 42 000 ha brûlés, 220 000 personnes évacuées, sur une zone déjà touchée en 2022), ce projet construit un entrepôt de données qui aide le **SDIS 33** à préparer ses décisions face aux grands feux de forêt. Le SDIS 33 est le commanditaire retenu par hypothèse, faute de commande écrite.

Le projet comprend :

- un **pipeline de données** (raw → staging → intermédiaire → marts) ;
- un **entrepôt en étoile** dont la dimension territoire est historisée, pour suivre les fusions de communes ;
- des **indicateurs de pilotage** (KPI) calculés à partir de ces données.

---

## Sommaire

1. [Questions et décisions](#1-questions-et-décisions)
2. [Démarrage rapide](#2-démarrage-rapide)
3. [Architecture](#3-architecture)
4. [Sources de données](#4-sources-de-données)
5. [Résultats](#5-résultats)
6. [Indicateurs de pilotage (UE01.B)](#6-indicateurs-de-pilotage-ue01b)
7. [Limites](#7-limites)
8. [Organisation du dépôt](#8-organisation-du-dépôt)
9. [Branches et livrables](#9-branches-et-livrables)

---

## 1. Questions et décisions

Chaque table du modèle répond à l'une de ces quatre questions. Les données qui ne servent aucune d'elles sont écartées, avec une justification dans `docs/minimisation.md`.

| # | Question | Décision éclairée | Marts |
|---|---|---|---|
| Q1 | Demain, quelles zones de Gironde ont le danger de feu le plus élevé ? | Surveillance et prépositionnement quotidiens | `mart_q1_danger_communes_semaine` |
| Q2 | Sur quelles semaines se concentrent les départs de feu ? La saison commence-t-elle plus tôt qu'il y a dix ans ? | Calendrier et volume des saisonniers | `mart_q2_departs_semaine`, `mart_q2_saison_annee` |
| Q3 | À partir de quel niveau de danger, et de combien de feux simultanés, un départ devient-il un grand feu (plus de 100 ha) ? | Demande anticipée de renforts extra-départementaux | `mart_q3_grands_feux_contexte`, `mart_q3_taux_grands_feux` |
| Q4 | Quelles communes combinent végétation inflammable et forte présence humaine ? | Priorités de protection des points sensibles | `mart_q4_exposition_communes` |

Le périmètre de décision du SDIS est le prépositionnement, les effectifs saisonniers, les renforts et la conduite de la lutte. Les évacuations, le contrôle du débroussaillement et l'aménagement forestier relèvent d'autres acteurs : ils sont hors périmètre.

---

## 2. Démarrage rapide

### Avec Docker (recommandé)

```bash
docker compose run --rm app make all
```

### Sans Docker

Il faut Python 3.11 ou plus récent.

```bash
python -m venv .venv
.venv/bin/pip install -r requirements.txt
make all
```

### Cibles du Makefile

| Cible | Rôle |
|---|---|
| `make ingest` | Télécharge les sources, calcule leur empreinte SHA-256, les stocke telles quelles avec leur provenance et les charge dans `raw.*`. Un fichier déjà chargé ne l'est pas une seconde fois. |
| `make build` | `dbt seed` puis `dbt run` : couches staging, intermédiaire et marts. |
| `make test` | Tests de qualité, de non-perte et de la dimension historisée. Une règle `error` bloque, une règle `warn` alerte. |
| `make docs` | `dbt docs generate` (lineage) et génération de `docs/dictionnaire_donnees.md`. |
| `make requetes` | Exécute les requêtes de `dbt/analyses/` et écrit `docs/modele/requetes_resultats.md`. |
| `make all` | Les cinq cibles précédentes, dans l'ordre. |
| `make docs-serve` | Lineage interactif sur <http://localhost:8080>. Avec Docker : `docker compose run --rm --service-ports app make docs-serve`. |
| `make clean` | Supprime la base et les artefacts dbt. Les fichiers bruts de `data/raw/` sont conservés. |

### Indice de danger Copernicus (facultatif)

L'indice de danger météo de feu (FWI) historique vient de Copernicus CEMS. Il faut un compte EWDS personnel et avoir accepté la licence du jeu `cems-fire-historical-v1`. La clé est lue :

- soit dans `~/.cdsapirc` (lignes `url:` et `key:`) ;
- soit dans les variables `CDSAPI_URL` et `CDSAPI_KEY`, par exemple via un fichier `.env` non versionné.

Sans clé, le pipeline tourne sans FWI. Les requêtes en attente chez Copernicus sont mémorisées et reprises au lancement suivant. L'attente maximale par lancement se règle avec `CEMS_MAX_WAIT` (900 secondes par défaut).

---

## 3. Architecture

```
sources ouvertes ──► ingestion/ (Python) ──► data/raw/<source>/<sha256>/ + provenance.json
                                               │
                                               ▼
                                   DuckDB : schéma raw  (+ registre et journal de chargement)
                                               │  dbt
                     ┌─────────────────────────┼──────────────────────────┐
                     ▼                         ▼                          ▼
                 staging              intermédiaire                   marts
          (typage, codes,      (correspondances, survivance,   (4 faits, 7 dimensions,
           un modèle/source)     table de rejet)                dim_territoire SCD2, Q1-Q4)
```

| Couche | Contenu |
|---|---|
| `ingestion/` | 8 sources. Chaque fichier est stocké dans `data/raw/<source>/<sha256>/` avec un `provenance.json` : URL, date de téléchargement, SHA-256, licence, millésime. Registre `raw.ingestion_registry` et journal `raw.load_log`, avec une ligne par tentative. |
| `dbt/models/staging` | Un modèle par table source : typage, renommage, normalisation des codes géographiques. Aucune jointure. |
| `dbt/models/intermediate` | Tables de correspondance (commune → maille FWI, commune → commune 2026), règles de survivance, table de rejet `int_rejets`. |
| `dbt/models/marts` | Faits et dimensions de l'étoile, dont `dim_territoire` historisée en SCD2 à partir du COG de l'INSEE, et les marts Q1 à Q4. |
| `dbt/analyses` | Requêtes « à date » et requêtes décisionnelles. |
| `dbt/tests` | Tests singuliers : non-perte, couverture, non-chevauchement des périodes. |

**Principes :**

- **Idempotence.** Un fichier dont le SHA-256 est déjà connu n'est pas rechargé. Rejouer `make all` ne crée aucun doublon.
- **Jointures sur des codes, jamais sur des libellés.** Les lignes qui ne se rapprochent pas vont dans la table de rejet.
- **Historisation du territoire.** Chaque fait se rattache à la version de la commune en vigueur à sa date.

**Choix techniques.** DuckDB, base dans un fichier local avec traitement par lots, et dbt-core avec dbt-duckdb. Le volume (quelques millions de lignes) et le rythme des décisions (quotidien ou annuel) ne justifient ni MinIO, ni Spark, ni Kafka, ni Elastic. Les justifications sont dans `docs/journal_decisions.md`.

---

## 4. Sources de données

Quatorze sources ont été examinées, fichier ouvert. Huit sont retenues ; les fiches de toutes les sources, y compris les sources écartées, sont dans `docs/sources/fiches/`.

| Source | Usage | Période chargée |
|---|---|---|
| BDIFF, départements 33 et 40 | Départs de feu et surfaces brûlées (Q1 à Q3) | 2006 → 2025 |
| Copernicus CEMS, FWI | Danger observé, par maille de 0,25° (Q1, Q3) | 01/01/2006 → 31/08/2026 |
| Météo des forêts | Danger prévu la veille, par département (Q1, Q3) | saisons 2024 → 2026 |
| INSEE, COG | Référentiel communal et historique des communes depuis 1943 | COG 2026 |
| IGN, ADMIN EXPRESS COG CARTO | Contours et centroïdes des communes | 2026 |
| IGN, BD TOPO Gironde | Bâtiments et végétation (Q4) | édition du 15/09/2026 |
| INSEE, capacité d'hébergement touristique | Approximation de la population saisonnière (Q4) | 2026 |
| INSEE, populations légales | Population résidente (Q4) | 2023 |

Les besoins sans source ouverte, comme les données internes du SDIS, figurent dans `docs/sources/manques.md`, avec la décision prise pour chacun : collecter, acheter, approcher par un proxy ou renoncer.

---

## 5. Résultats

| Contrôle | Résultat |
|---|---|
| Tests dbt | 109 tests : 106 réussis, 3 alertes attendues (QR07, QR08, QR33), aucun blocage |
| Non-perte | 5 460 feux en staging = 5 453 consolidés + 7 doublons rejetés ; surfaces et bâtiments réconciliés avec les sources |
| Idempotence | Second `make ingest` : aucun fichier rechargé, tables raw identiques |
| Q3 | Part des feux de plus de 100 ha : de 0,08 % (FWI très faible) à 5,1 % (FWI extrême) ; 26 grands feux en 20 ans |
| Q4 | 93 communes sur 534 cumulent végétation inflammable et forte présence humaine |

Le détail des requêtes est dans `docs/modele/requetes_resultats.md`, celui de la qualité dans `docs/qualite/rapport_qualite.md`.

---

## 6. Indicateurs de pilotage (UE01.B)

Le dossier `kpi/` reprend la question Q2 sous forme de décision chiffrée : **pour la saison 2027, le SDIS 33 doit-il avancer le renfort de ses saisonniers au 1er juin, au 15 juin, ou le garder sur juillet-août ?**

| Fichier | Contenu |
|---|---|
| `kpi/G14_Atelier1_KPI.md` (et `.pdf`) | Décision, indicateurs candidats, arbre GQM, fiches KPI, calcul, effet pervers |
| `kpi/G14_Atelier1_calcul.ipynb` | Calcul de K1, K2 et K4 à partir de la BDIFF et du COG 2026 |
| `kpi/G14_modele_temperature_sol_hypothese.md` | Note de conception : modèle de risque localisé à partir de la température du sol mesurée par satellite |
| `kpi/figures/` | Graphiques produits par le notebook |

**Résultat principal (Gironde, 2021-2025).** K1 compare les départs de feu par jour en juin à ceux de juillet-août. Sa médiane est de **34,4 %** : un jour de juin compte environ un tiers des départs d'un jour de juillet-août. Cette conclusion résiste aux tests de sensibilité : 33,3 % sans l'année 2024, incomplète, et 45,2 % en ajoutant les Landes.

**Piste étudiée.** La note sur la température du sol propose d'indiquer chaque jour de juin les zones d'environ 1 km où un départ risque le plus de grandir, pour y placer un renfort ciblé : c'est une option intermédiaire entre le statu quo et un renfort complet dès le 1er juin. Les hypothèses sont posées mais pas encore testées.

---

## 7. Limites

- L'incendie de Saumos 2026 n'est pas encore dans la BDIFF, publiée une fois par an : Q2 et Q3 s'arrêtent à 2025.
- Le FWI historique est un danger **observé** (réanalyse). Pour Q3, il sert d'approximation du danger **prévu** la veille.
- Plusieurs seuils sont des hypothèses à faire valider par le SDIS : un grand feu à 100 ha, les classes de danger FWI d'EFFIS (`non vérifié`), les quartiles qui définissent le double enjeu de Q4.
- La population saisonnière est approchée par l'hébergement marchand : les résidences secondaires n'y sont pas.
- Les données internes du SDIS (interventions, moyens, effectifs) ne sont pas publiques.

Les obstacles rencontrés et leurs contournements sont dans `docs/obstacles.md`.

---

## 8. Organisation du dépôt

```
.
├── Dockerfile, docker-compose.yml, Makefile, requirements.txt
├── ingestion/                 # téléchargement, provenance, chargement raw
├── scripts/                   # génération du dictionnaire et des résultats de requêtes
├── dbt/
│   ├── models/{staging,intermediate,marts}/
│   ├── seeds/                 # tables de correspondance maintenues à la main
│   ├── analyses/              # requêtes à date et décisionnelles
│   ├── macros/
│   └── tests/                 # tests singuliers
├── kpi/                       # indicateurs de pilotage (UE01.B)
├── data/raw/                  # fichiers téléchargés (non versionnés)
└── docs/
    ├── 01_analyse_commande.md       # questions, termes ambigus, besoins, données idéales
    ├── sources/                     # fiches des sources, matrice questions × sources, manques
    ├── qualite/                     # profils, défaillances, règles et seuils, rapport de qualité
    ├── minimisation.md              # champ, question servie, caractère personnel
    ├── modele/                      # étoile, matrice en bus, SCD2, résultats des requêtes
    ├── dictionnaire_donnees.md      # toutes les tables et colonnes (généré depuis dbt)
    ├── journal_decisions.md         # décisions, alternatives écartées, justifications
    └── obstacles.md                 # obstacles, causes, contournements
```

---

## 9. Branches et livrables

Chaque étape du projet a sa branche. Les branches sont empilées : chacune contient tout le travail des étapes précédentes.

| Branche | Étape | Livrable |
|---|---|---|
| `t00-socle` | Socle : Docker, dbt-duckdb, Makefile | — |
| `t01-analyse-commande` | Analyse de la commande | Dossier de sources v1 |
| `t02-fiches-sources` | Fiches d'identité des sources | Dossier de sources v1 |
| `t03-matrice-manques` | Matrice questions × sources, manques | Dossier de sources v1 |
| `t04-qualite` | Profils et règles de qualité | Dossier de sources v1 |
| `t05-minimisation` | Minimisation | **Dossier de sources v1** |
| `t06-raw-staging` | Ingestion raw et staging | Pipeline v0.1 |
| `t07-consolidation` | Correspondances, rejets, non-perte | **Pipeline v0.1** |
| `t08-etoile` | Étoile, matrice en bus, premiers marts | Étoile historisée |
| `t09-scd2` | Dimension territoire SCD2, requêtes décisionnelles | **Étoile historisée** |
| `t10-documentation` | Dictionnaire, lineage, rapport de qualité | **Rendu final** |
| `kpi` | Indicateurs de pilotage (UE01.B) | Atelier KPI |
| `Dev` | Intégration de `t10-documentation` et de `kpi` | Version complète |

---

Licence : MIT (voir `LICENSE`).
