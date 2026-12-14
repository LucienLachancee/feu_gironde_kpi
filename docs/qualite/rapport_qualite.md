# Rapport de qualité

État à l'exécution de `make all` du 18/11/2026, suivie d'un second `make ingest` (idempotence). Profils : `profils.md` ; défaillances : `defaillances.md` ; règles et seuils : `regles_qualite.md`.

## 1. Synthèse

| Indicateur | Valeur | Lecture |
|---|---|---|
| Tests dbt | **109** : 106 réussis, **3 alertes**, 0 blocage | aucune règle bloquante violée |
| Sources chargées | 8 sources, 14 tables raw de données + registre d'ingestion + journal de chargement ; chaque fichier avec URL, date, SHA-256, licence, millésime | provenance complète |
| Idempotence | second `make ingest` : 34 fichiers reconnus par leur empreinte, **0 rechargé**, tables raw identiques | rejouable sans doublon |
| Non-perte des feux | 5 460 feux en staging = 5 453 consolidés + 7 rejetés ; 40 013,92 ha = 40 013,36 + 0,56 | réconcilié (NP01, NP04) |
| Non-perte des bâtiments | livraison BD TOPO = bâtiments de Gironde + 121 870 hors Gironde + 69 hors contours | réconcilié (NP02) |
| Couverture FWI | 5 453 feux sur 5 453 ont un FWI ; 99 mailles × 7 548 jours (01/01/2006 → 31/08/2026) | complet après correction O11 |
| Couverture territoriale | toutes les communes de Gironde et des Landes (COG 2026) ont un contour, une maille FWI, une population et une ligne d'hébergement | QR34, QR35, QR50, QR60, QR72 |

## 2. Les trois alertes, et ce qu'elles changent pour la décision

| Test | Résultat | Cause | Décision exposée | Ce qu'on fait |
|---|---|---|---|---|
| QR07 — fiches BDIFF même commune, même minute | 37 couples | saisies multiples ou feux réellement simultanés : la BDIFF ne permet pas de trancher | Q3 : le nombre de feux simultanés peut être légèrement gonflé | les 7 doublons **stricts** (même surface) sont rejetés ; les autres sont gardés et signalés (`meme_commune_meme_minute`, D34) |
| QR08 — année < 50 % de la médiane des 10 précédentes | 7 années-département (dont 2024 en Gironde : 29 feux) | baisse réelle ou saisie incomplète : **non vérifié** | Q2 : une tendance « la saison recule » ou une moyenne décennale tirée vers le bas → moins de saisonniers | ne pas conclure sur 2024 seule ; complétude `non vérifié` (aucune source de comparaison) |
| QR33 — FWI de moins de 30 jours | dernière date 31/08/2026 | jeu consolidé Copernicus arrêté fin août ; mises à jour suspendues (O06) | Q1 : l'historique FWI ne sert pas au « demain » ; la prévision vient de la Météo des forêts | normal pour un usage historique (Q3) ; l'alerte rappelle de ne pas l'utiliser comme prévision |

## 3. Rejets

Table `int_rejets` : une ligne par enregistrement écarté (source, clé, motif, mesure).

| Source | Motif | Lignes | Mesure |
|---|---|---|---|
| BDIFF | `doublon_probable` (même commune, même minute, même surface) | 7 | 0,56 ha |
| BD TOPO bâtiments | `hors_gironde` (la livraison « Gironde » déborde sur 4 départements) | 121 870 | 121 870 bâtiments |
| BD TOPO bâtiments | `hors_contours` (centroïde hors de tout contour communal, littoral) | 69 | 69 bâtiments |

Aucun feu n'est rejeté pour commune inconnue à sa date ni pour successeur 2026 introuvable : les 33 codes
de communes disparues depuis sont rattachés par la dimension territoire historisée (`dim_territoire`).

## 4. Défaillances détectées pendant la construction

| Obstacle | Défaut | Ce qu'il aurait faussé | Garde-fou |
|---|---|---|---|
| O05 | DuckDB 2.0.0 renvoyait des résultats faux sur un filtre spatial | rattachement bâti / végétation aux communes (Q4) | version épinglée, contrôle croisé |
| DQ10 | BD TOPO « Gironde » contient 8,4 % de bâtiments d'autres départements | Q4 gonflé de 9 % | rejet `hors_gironde`, NP02 |
| DQ13 | hébergement : totaux et détails dans la même colonne | capacité d'accueil × 2 ou × 3 (Q4) | QR52 (total = somme des détails) |
| O11 | zéro négatif dans l'identifiant de maille : 168 feux de l'est du département sans FWI | Q3 biaisé géographiquement | QR35 (bloquer) |

## 5. Portée des résultats par question

| Question | Fiable pour | À ne pas en tirer | Point non vérifié |
|---|---|---|---|
| Q1 — où prépositionner demain | classer les communes par historique de départs à la même période, avec le niveau Météo des forêts de la veille (département, 2024 →) | un danger **par commune** à J+1 : la prévision publique est départementale | précision locale du FWI (maille de 25 km environ) |
| Q2 — calendrier des saisonniers | volumes de départs par semaine, 2006-2025 | « la saison commence plus tard » à partir de la seule date du 10ᵉ départ (D47) | complétude de 2024 (QR08) |
| Q3 — renforts la veille | ordre de grandeur : le taux de grands feux monte avec la classe de danger (0,08 % en « très faible », 5,1 % en « extrême ») | un seuil chiffré : 26 grands feux en 20 ans, Saumos 2026 absent de la BDIFF (DQ01) | seuils des classes FWI EFFIS (D42) ; seuil de 100 ha (hypothèse) |
| Q4 — points sensibles | comparer les communes de Gironde entre elles (93 communes à double enjeu) | une population exposée exacte : estimation par la part de bâtiments exposés | résidences secondaires absentes (DQ14) ; définition du bâti exposé (DQ11) |

## 6. Règles tolérées (documentées, sans test bloquant)

- **Cause des feux** non chargée (renseignée à 43 %, risque de ré-identification) : DQ06, minimisation.
- **Végétation sans date** (76 % des polygones) : DQ12 ; une commune brûlée en 2022 garde peut-être sa
  végétation d'avant.
- **FWI = danger observé (réanalyse)**, utilisé comme approximation du danger prévu pour Q3 : DQ08, M2.
- **Proxy de population saisonnière** limité à l'hébergement marchand : DQ14, M4.
