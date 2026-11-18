# Obstacles rencontrés

## O01 — dbt absent de l'environnement de développement (T0)

- **Constat** : `dbt: command not found`.
- **Cause** : environnement fourni sans dbt.
- **Impact** : `make all` invérifiable sans installation.
- **Contournement** : venv local `.venv` créé avec `uv`, versions épinglées de `requirements.txt`. Le `Makefile` utilise `.venv/bin/*` s'il existe, sinon les outils du `PATH` (image Docker).
- **Statut** : résolu.

## O02 — Docker non disponible pour la vérification (T0)

- **Constat** : `docker compose run --rm app make all` ne peut pas être exécuté dans l'environnement de développement.
- **Cause** : environnement de développement conteneurisé, sans Docker.
- **Impact** : l'exécution sous Docker est `non vérifié` (Docker absent).
- **Contournement** : `make all` vérifié avec le venv ; le `Dockerfile` installe le même `requirements.txt`.
- **Statut** : ouvert (test de `docker compose` à faire sur un poste avec Docker).

## O03 — BDIFF : chaîne de certificats TLS incomplète (T2)

- **Constat** : `curl: (60) SSL certificate problem: unable to get local issuer certificate` sur `bdiff.agriculture.gouv.fr` (idem avec `requests`).
- **Cause** (`openssl s_client`) : certificat émis par « GEANT TLS RSA 1 » (HARICA) présenté avec un mauvais intermédiaire (« GEANT OV RSA CA 4 », Sectigo/USERTrust).
- **Impact** : téléchargement BDIFF impossible sans correction.
- **Contournement** : intermédiaire correct téléchargé depuis l'URL AIA (`http://crt.harica.gr/HARICA-GEANT-TLS-R1.cer`) et ajouté au magasin `certifi` ; chaîne validée jusqu'à « HARICA TLS RSA Root CA 2021 ». Vérification TLS maintenue (pas de `verify=False`).
- **Statut** : contourné (automatisé dans l'ingestion) ; à signaler au producteur (contact indiqué dans les mentions légales).

## O04 — BDIFF : licence contradictoire (T2)

- **Constat** : data.gouv.fr affiche « Licence Ouverte v2.0 » ; les mentions légales du zip (§7) interdisent la vente, exigent « l'intégrité des données (aucune modification) » et indiquent que « les droits de reproduction sont réservés et strictement limités ».
- **Cause** : deux licences différentes publiées pour le même jeu.
- **Impact** : usage commercial exclu ; transformation des données contestable.
- **Contournement** : usage pédagogique et non commercial ; fichier brut conservé intact (raw, SHA-256) ; tables dérivées citant « Source : BDIFF, bdiff.agriculture.gouv.fr ». Licence notée « contradictoire » dans la fiche.
- **Statut** : documenté, non levé (question à poser au producteur avant tout usage hors du cours).

## O05 — DuckDB 2.0.0 : résultats faux sur un filtre spatial (T2)

- **Constat** : duckdb 2.0.0 + spatial, couche végétation BD TOPO : `count(*) where nature in (…) and st_area(geom) >= 1e5` renvoie 10, contre 3 190 avec `sum(case when … then 1 else 0 end)` ; `where st_area(geom) >= 1e5` seul renvoie 109 lignes, contre 9 070.
- **Cause** : défaut probable de la 2.0.0 (optimisation des filtres), non investigué plus loin. Sous duckdb 1.4.5, les deux formulations donnent 3 190 et 9 070.
- **Impact** : calculs spatiaux faux.
- **Contournement** : duckdb épinglé en 1.4.5 dans `requirements.txt` (compatible dbt-duckdb 1.11.1) ; calculs de T2 refaits en 1.4.5. Tout résultat surprenant est vérifié par un second calcul indépendant.
- **Statut** : résolu.

## O06 — Copernicus CEMS : arrêt des mises à jour et file d'attente variable (T2)

- **Constat** : avertissement de l'API « *On Monday, 16th November 2026, updates to this dataset will cease until further notice. A new mars configuration is required…* ». Requête de 31 jours : 20 s ; requête sur 2026 : plus de 10 min en file.
- **Cause** : arrêt annoncé par le producteur ; variabilité de la file non expliquée par l'API.
- **Impact** : pas de données après mi-novembre 2026 ; durée de `make ingest` imprévisible.
- **Contournement** : une requête par année, mise en cache dans `data/raw` (année chargée non redemandée) ; délai d'attente long ; clé absente ou API muette → source journalisée `unavailable`, pipeline poursuivi (modèles vides, tests en alerte).
- **Statut** : contourné ; reprise des mises à jour à surveiller.

## O07 — EFFIS : certificat TLS expiré (T2)

- **Constat** : `curl: (60) SSL certificate problem: certificate has expired` sur `data.effis.emergency.copernicus.eu` (cible de la redirection). Deux essais le 17/11/2026.
- **Cause** : certificat valide du 27/04/2026 au 11/11/2026 (openssl).
- **Impact** : fichier non téléchargé ; aucune décision du SDIS n'en dépend (contexte Saumos 2026 seulement).
- **Contournement** : vérification TLS maintenue (authenticité non garantie sinon) ; fiche remplie avec `non vérifié` ; source écartée du pipeline v0.1.
- **Statut** : à réessayer après renouvellement du certificat.

## O08 — IFM horaire communautaire et Prométhée inaccessibles (T2)

- **Constat** : IFM horaire (`open-ifm.b-cdn.net`) : HTTP 403 « *Domain suspended or not configured* » ; Prométhée (`www.promethee.com`) : certificat ne correspondant pas au nom de domaine.
- **Cause** : domaine suspendu (IFM) ; certificat d'un autre domaine (Prométhée).
- **Impact** : nul : sources déjà candidates au rejet (qualité non garantie ; hors emprise).
- **Contournement** : rejet argumenté dans les fiches 05 et 13.
- **Statut** : documenté.

## O09 — Coupures pendant le téléchargement des archives IGN (T6)

- **Constat** : `ChunkedEncodingError: IncompleteRead(13778030 bytes read, 50355913 more expected)` sur ADMIN EXPRESS (64 Mo) et `SSLError: record layer failure` sur la BD TOPO (602 Mo), au premier essai.
- **Cause** : coupure réseau ou serveur en cours de transfert (non reproduite au second essai).
- **Impact** : archives incomplètes, chargement impossible.
- **Contournement** : `http_download` reprend le transfert (en-tête `Range`), jusqu'à 6 tentatives, et vérifie la taille reçue. Éditions IGN datées dans l'URL non retéléchargées une fois chargées (`skipped_immutable`).
- **Statut** : résolu.

## O10 — File d'attente Copernicus bloquée et requêtes orphelines (T6)

- **Constat** : à 11 h, aucune requête FWI démarrée depuis plus de 30 min (statut « accepted ») ; au commit T7, les 21 requêtes annuelles toujours « accepted » (la plus ancienne depuis 10 h 33). Deux requêtes orphelines, créées par des tests interrompus en T2 (10:08 et 10:18), restent en file, à annuler depuis l'espace EWDS du compte du projet ; sinon expiration d'elles-mêmes (délai `non vérifié`).
- **Cause** : file d'attente côté Copernicus (non maîtrisée par le pipeline).
- **Impact** : FWI indisponible au moment des commits T6 et T7.
- **Contournement** (`ingestion/cems.py`) : identifiant de chaque requête mémorisé et réutilisé (aucune requête en double) ; soumission de toutes les années d'abord ; attente plafonnée (`CEMS_MAX_WAIT`, 900 s par défaut) ; au-delà, année journalisée `unavailable` et reprise au `make ingest` suivant. Sans FWI, le pipeline reste vert : `stg_cems__fwi` vide, QR33 en alerte.
- **Statut** : contourné.
- **Résolution (T10)** : le 18/11/2026, les 21 requêtes étaient « successful ». Le `make all` suivant a repris les identifiants mémorisés (aucune resoumission) et chargé 747 252 valeurs FWI (99 mailles × 7 548 jours, du 01/01/2006 au 31/08/2026 : le jeu consolidé s'arrête fin août 2026). Statut : résolu. QR33 reste en alerte, à juste titre : dernière date FWI (31/08/2026) à plus de 30 jours (O06). Les deux requêtes orphelines restent en file.

## O11 — Zéro négatif dans l'identifiant de maille FWI : 168 feux sans danger (T10)

- **Constat** : FWI chargé, 168 feux sur 5 453 (3 %) restaient sans FWI, toutes années, tous près du méridien de Greenwich (est de la Gironde et des Landes). Requête `select f.commune_code_2026, m.maille_id from fct_departs_feu f join dim_commune m … where f.fwi_jour is null` → mailles `44.50_-0.00`, `45.00_-0.00` ; le FWI contient `44.50_0.00`.
- **Cause** : `round(longitude / 0.25) * 0.25` donne un zéro négatif pour une longitude légèrement négative (−0,1°), que `printf('%.2f')` écrit `-0.00` : les identifiants ne se joignent plus. QR34 vérifie que chaque commune a une maille, pas que cette maille existe dans le FWI.
- **Impact** (évité) : Q3 calculée sur 97 % des feux, en perdant systématiquement l'est du département (biais géographique) ; Q1 affichant ces communes en danger « inconnu ».
- **Contournement** : `+ 0.0` après l'arrondi dans la table de correspondance et le staging FWI ; nouveau test QR35 (bloquer) : toute maille rattachée à une commune existe dans la grille FWI. Résultat : 5 453 feux sur 5 453 ont un FWI. Une jointure sans perte de lignes peut perdre l'information : le taux de valeurs rapprochées se teste, pas seulement le nombre de lignes.
- **Statut** : résolu.
