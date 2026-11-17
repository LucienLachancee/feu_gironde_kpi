# Feux de forêt Gironde — pipeline décisionnel (UE01.A)

Pipeline raw → staging → intermédiaire → marts et entrepôt en étoile au service des décisions du
SDIS 33 (commanditaire supposé, D01) face aux grands feux de forêt.

```bash
docker compose run --rm app make all          # avec Docker
uv venv .venv && uv pip install --python .venv/bin/python -r requirements.txt && make all   # sans Docker
```

| Cible | Rôle |
|---|---|
| `make ingest` | téléchargement, SHA-256, stockage tel quel avec provenance, chargement `raw.*` ; un fichier déjà chargé ne l'est pas deux fois ; une ligne par tentative dans `raw.load_log` |
| `make build` | `dbt seed` + `dbt run` |
| `make test` | tests dbt (`error` bloque, `warn` alerte) |
| `make docs` | `dbt docs generate` (lineage) |
| `make requetes` | exécute `dbt/analyses/` → `docs/modele/requetes_resultats.md` |
| `make all` | les cinq dans l'ordre |
| `make clean` | supprime la base et les artefacts dbt (garde `data/raw`) |

Sources chargées (`ingestion/sources.py`) : BDIFF (33, 40), FWI Copernicus CEMS, Météo des forêts, COG
INSEE 2026, IGN ADMIN EXPRESS COG CARTO 2026, IGN BD TOPO Gironde, hébergement touristique INSEE 2026,
populations légales INSEE 2023. Fichiers dans `data/raw/<source>/<sha>/` avec `provenance.json` (URL,
date, SHA-256, licence, millésime).

FWI Copernicus : clé EWDS dans `~/.cdsapirc` (`url`, `key`) ou `CDSAPI_URL` / `CDSAPI_KEY` (`.env`
non versionné) et licence du jeu `cems-fire-historical-v1` acceptée sur le compte. Sans clé, le
pipeline tourne sans FWI. Les requêtes en file sont mémorisées et reprises au lancement suivant ;
attente maximale par lancement : `CEMS_MAX_WAIT` secondes (900 par défaut).

Décisions : `docs/journal_decisions.md` · obstacles : `docs/obstacles.md`.
