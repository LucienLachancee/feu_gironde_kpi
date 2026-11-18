# Feux de forêt Gironde — pipeline décisionnel (UE01.A)

Pipeline raw → staging → intermédiaire → marts et entrepôt en étoile au service des décisions du
SDIS 33 (commanditaire supposé, D01) face aux grands feux de forêt.

| # | Question | Décision | Marts | Requêtes (`dbt/analyses/`) |
|---|---|---|---|---|
| Q1 | Demain, quelles zones ont le danger de feu le plus élevé ? | prépositionnement quotidien | `mart_q1_danger_communes_semaine` | `d1_q1_prepositionnement_demain` |
| Q2 | Sur quelles semaines se concentrent les départs ; la saison commence-t-elle plus tôt ? | calendrier des saisonniers | `mart_q2_departs_semaine`, `mart_q2_saison_annee` | `d4_q2_calendrier_saisonniers` |
| Q3 | À partir de quel danger et de combien de feux simultanés un départ devient-il grand (100 ha) ? | renforts la veille | `mart_q3_grands_feux_contexte`, `mart_q3_taux_grands_feux` | `d2_q3_seuil_renforts`, `d5_q3_seuil_danger_fwi` |
| Q4 | Quelles communes combinent végétation inflammable et présence humaine ? | protection des points sensibles | `mart_q4_exposition_communes` | `d3_q4_points_sensibles` |

## Exécution

```bash
docker compose run --rm app make all          # avec Docker
uv venv .venv && uv pip install --python .venv/bin/python -r requirements.txt && make all   # sans Docker
```

| Cible | Rôle |
|---|---|
| `make ingest` | téléchargement, SHA-256, stockage tel quel avec provenance, chargement `raw.*` ; un fichier déjà chargé ne l'est pas deux fois ; une ligne par tentative dans `raw.load_log` |
| `make build` | `dbt seed` + `dbt run` |
| `make test` | tests de qualité, de non-perte et SCD2 (`error` bloque, `warn` alerte) |
| `make docs` | `dbt docs generate` (lineage) + `docs/dictionnaire_donnees.md` |
| `make requetes` | exécute `dbt/analyses/` → `docs/modele/requetes_resultats.md` |
| `make all` | les cinq dans l'ordre |
| `make docs-serve` | lineage interactif sur http://localhost:8080 (Docker : `docker compose run --rm --service-ports app make docs-serve`) |
| `make clean` | supprime la base et les artefacts dbt (garde `data/raw`) |

FWI Copernicus : clé EWDS dans `~/.cdsapirc` (`url`, `key`) ou `CDSAPI_URL` / `CDSAPI_KEY` (`.env`
non versionné) et licence du jeu `cems-fire-historical-v1` acceptée sur le compte. Sans clé, le
pipeline tourne sans FWI. Les requêtes en file sont mémorisées et reprises au lancement suivant ;
attente maximale par lancement : `CEMS_MAX_WAIT` secondes (900 par défaut).

## Architecture

| Couche | Contenu |
|---|---|
| `ingestion/` (Python) | 8 sources ; fichiers dans `data/raw/<source>/<sha>/` avec `provenance.json` (URL, date, SHA-256, licence, millésime) ; registre `raw.ingestion_registry`, journal `raw.load_log` |
| `dbt/models/staging` | un modèle par table source : typage, renommage, codes normalisés, aucune jointure |
| `dbt/models/intermediate` | correspondances (commune → maille, commune → successeur 2026), survivance, table de rejet `int_rejets` |
| `dbt/models/marts` | 4 faits, 7 dimensions dont `dim_territoire` (SCD2), marts Q1-Q4 |
| `dbt/analyses` | requêtes à date et décisionnelles |

Stack (D04) : DuckDB (fichier local, traitement par lots) et dbt-core / dbt-duckdb. MinIO, Spark, Kafka
et Elastic ne répondent à aucun besoin ici (quelques millions de lignes, décisions quotidiennes ou
annuelles, pas de recherche plein texte).

| Source | Usage | Période chargée |
|---|---|---|
| BDIFF (33, 40) | départs de feu, surfaces (Q1-Q3) | 2006 → 2025 |
| Copernicus CEMS, FWI | danger observé par maille de 0,25° (Q1, Q3) | 01/01/2006 → 31/08/2026 |
| Météo des forêts | danger prévu la veille par département (Q1, Q3) | saisons 2024 → 2026 |
| INSEE COG | référentiel et dimension territoire SCD2 | COG 2026, historique depuis 1943 |
| IGN ADMIN EXPRESS COG CARTO | contours, centroïdes | 2026 |
| IGN BD TOPO Gironde | bâtiments, végétation (Q4) | édition 2026-09-15 |
| INSEE hébergement touristique | proxy de population saisonnière (Q4) | 2026 |
| INSEE populations légales | population résidente (Q4) | 2023 |

## Résultats (18/11/2026)

| Contrôle | Résultat |
|---|---|
| Tests dbt | 109 : 106 réussis, 3 alertes (QR07, QR08, QR33), 0 blocage |
| Non-perte | 5 460 feux en staging = 5 453 consolidés + 7 doublons rejetés ; surfaces et bâtiments réconciliés |
| Idempotence | second `make ingest` : aucun fichier rechargé, tables raw identiques |
| Q3 | taux de feux > 100 ha : 0,08 % (FWI très faible) à 5,1 % (FWI extrême) ; 26 grands feux en 20 ans |
| Q4 | 93 communes sur 534 cumulent les deux enjeux |

## Limites

- Saumos 2026 absent de la BDIFF (publication annuelle) : Q2 et Q3 s'arrêtent à 2025.
- FWI = danger observé (réanalyse), approximation du danger prévu pour Q3.
- Hypothèses : grand feu = 100 ha ; classes FWI EFFIS (`non vérifié`) ; quartiles du double enjeu.
- Population saisonnière approchée par l'hébergement marchand (résidences secondaires absentes).
- Données internes du SDIS non publiques (M5).

## Documentation

| Document | Contenu |
|---|---|
| `docs/01_analyse_commande.md` | questions, termes ambigus, besoins, données idéales |
| `docs/sources/` | fiches des sources, matrice questions × sources, manques |
| `docs/qualite/` | profils, défaillances, règles et seuils, rapport de qualité |
| `docs/minimisation.md` | champ / question / décision / caractère personnel |
| `docs/modele/` | grains, étoile, matrice en bus, SCD2, résultats des requêtes (généré) |
| `docs/dictionnaire_donnees.md` | toutes les tables et colonnes (généré depuis dbt) |
| `docs/journal_decisions.md` | décisions, alternatives, justifications |
| `docs/obstacles.md` | obstacles, causes, contournements |
