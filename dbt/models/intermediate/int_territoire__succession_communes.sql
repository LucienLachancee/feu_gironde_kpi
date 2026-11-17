-- Table de correspondance : tout code commune ayant existé en Gironde ou dans les Landes depuis 1943
-- → commune du COG 2026 qui lui succède (fusions, communes nouvelles). Jointure sur les codes, jamais
-- sur les libellés (règle du projet : jointure sur codes). Sert à agréger l'historique sur la géographie actuelle
-- quand la question le demande (Q1 : où prépositionner aujourd'hui), sans perdre la version à date.
with recursive
codes as (
    select distinct commune_code
    from {{ ref('stg_insee__cog_communes_historique') }}
    where type_commune = 'COM' and substr(commune_code, 1, 2) in ('33', '40')
),
communes_2026 as (
    select commune_code from {{ ref('stg_insee__cog_communes') }}
    where type_commune = 'COM' and departement_code in ('33', '40')
),
-- Arcs « absorbé par » : commune → commune, code différent, événements de fusion ou de recodage.
-- Exclus : 20 (création) et 21 (rétablissement), qui iraient dans le sens inverse.
arcs as (
    select distinct commune_code_avant as code_de, commune_code_apres as code_vers, date_effet
    from {{ ref('stg_insee__cog_mouvements') }}
    where type_commune_avant = 'COM' and type_commune_apres = 'COM'
      and commune_code_avant <> commune_code_apres
      and type_evenement in (31, 32, 33, 34, 41, 50)
),
chemin(code_origine, code_courant, nb_etapes, date_derniere_etape) as (
    select commune_code, commune_code, 0, cast(null as date) from codes
    union all
    select c.code_origine, a.code_vers, c.nb_etapes + 1, a.date_effet
    from chemin c
    join arcs a
      on a.code_de = c.code_courant
     and (c.date_derniere_etape is null or a.date_effet >= c.date_derniere_etape)
    where c.nb_etapes < 10
),
aboutissements as (
    select ch.code_origine, ch.code_courant as commune_code_2026, ch.nb_etapes
    from chemin ch
    join communes_2026 c26 on c26.commune_code = ch.code_courant
)
select
    code_origine                                   as commune_code_historique,
    -- s'il existe plusieurs aboutissements (cas d'une scission), on ne choisit pas : ambigu = rejet
    case when count(distinct commune_code_2026) = 1 then min(commune_code_2026) end as commune_code_2026,
    min(nb_etapes)                                 as nb_etapes,
    count(distinct commune_code_2026) > 1          as est_ambigu
from aboutissements
group by code_origine
