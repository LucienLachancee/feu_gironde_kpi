"""Les 8 sources retenues (docs/sources/matrice_questions_sources.md) : téléchargement et chargement raw.

Raw = copie fidèle : colonnes du fichier en texte, noms d'origine en minuscules, plus _source_id et
_sha256 (D25). Exception BD TOPO / ADMIN EXPRESS : seules les couches et colonnes utiles (minimisation).
Les tables raw sont créées vides au départ : sans clé Copernicus, le pipeline reste exécutable.
"""

from __future__ import annotations

import datetime as dt
import tempfile
import zipfile
from pathlib import Path

import certifi
import requests

from ingestion import cems
from ingestion.common import USER_AGENT, RawFile, Source, http_download, local_copy

TODAY = dt.date.today()
CERTS = Path(__file__).resolve().parent / "certs"


def load_csv(con, rf: RawFile, table: str, path: Path | None = None, **opts) -> int:
    """CSV tout en texte vers raw.<table> ; une colonne du DDL absente du fichier reste NULL
    (schémas qui varient d'une année à l'autre, ex. Météo des forêts)."""
    cols = [r[0] for r in con.execute(f"describe raw.{table}").fetchall() if not r[0].startswith("_")]
    options = ", ".join(f"{k}={v}" for k, v in {"all_varchar": "true", "header": "true", **opts}.items())
    src = f"read_csv('{path or rf.path}', {options})"
    file_cols = {r[0].lower(): r[0] for r in con.execute(f"describe select * from {src}").fetchall()}
    select = ", ".join(f'"{file_cols[c]}"' if c in file_cols else "null" for c in cols)
    target = ", ".join(f'"{c}"' for c in cols)
    con.execute(f"insert into raw.{table} ({target}, _source_id, _sha256) select {select}, ?, ? from {src}",
                [rf.source_id, rf.sha256])
    return con.execute(f"select count(*) from raw.{table} where _sha256 = ?", [rf.sha256]).fetchone()[0]


def ddl_text(table: str, cols: list[str]) -> str:
    body = ", ".join(f'"{c}" varchar' for c in cols)
    return f"create table if not exists raw.{table} ({body}, _source_id varchar not null, _sha256 varchar not null)"


def from_zip(member: str, table: str, **opts):
    """Chargeur : extrait un CSV d'une archive zip puis le charge."""
    def load(con, rf):
        with tempfile.TemporaryDirectory() as work, zipfile.ZipFile(rf.path) as zf:
            return load_csv(con, rf, table, path=Path(zf.extract(member, work)), **opts)
    return load


def download(url: str, name: str, timeout: int = 300):
    return lambda tmp: (http_download(url, tmp / name, timeout=timeout), url)


# --- BDIFF : export du portail, Gironde + Landes, 2006 → année N−1 -----------------------------------
BDIFF_BASE = "https://bdiff.agriculture.gouv.fr"
BDIFF_FIN = dt.date(TODAY.year - 1, 12, 31)
BDIFF_COLS = [
    "année", "numéro", "département", "code insee", "nom de la commune", "date de première alerte",
    "surface parcourue (m2)", "surface forêt (m2)", "surface maquis garrigues (m2)",
    "autres surfaces naturelles hors forêt (m2)", "surfaces agricoles (m2)", "autres surfaces (m2)",
    "surface autres terres boisées (m2)", "surfaces non boisées naturelles (m2)",
    "surfaces non boisées artificialisées (m2)", "surfaces non boisées (m2)", "précision des surfaces",
    "type de peuplement", "nature", "décès ou bâtiments touchés", "nombre de décès",
    "nombre de bâtiments totalement détruits", "nombre de bâtiments partiellement détruits",
    "précision de la donnée",
]


def fetch_bdiff(tmp: Path):
    s = requests.Session()
    s.headers["User-Agent"] = USER_AGENT
    # Chaîne TLS incomplète côté serveur (O03) : certifi + intermédiaire HARICA ; vérification active.
    s.verify = str(tmp / "ca.pem")
    Path(s.verify).write_text(Path(certifi.where()).read_text() + (CERTS / "harica_geant_tls_rsa_1.pem").read_text())
    params = {"if[dateAlerteDeb][date]": "01/01/2006", "if[dateAlerteFin][date]": BDIFF_FIN.strftime("%d/%m/%Y"),
              "if[deprts][value]": "33,40", "if[submit]": ""}
    r = s.get(f"{BDIFF_BASE}/incendies", params=params, timeout=300)
    r.raise_for_status()
    z = s.get(f"{BDIFF_BASE}/incendies/zip", timeout=600)
    z.raise_for_status()
    (tmp / "incendies.zip").write_bytes(z.content)
    # Le zip change à chaque export (horodatage) : on hache le CSV, déterministe (D12).
    zipfile.ZipFile(tmp / "incendies.zip").extract("Incendies.csv", tmp)
    return tmp / "Incendies.csv", f"{r.url} -> {BDIFF_BASE}/incendies/zip"


def load_bdiff(con, rf):
    return load_csv(con, rf, "bdiff__incendies", skip=3, delim="';'", quote="'\"'", escape="'\"'", strict_mode="false")


# --- FWI Copernicus CEMS : une source par année -------------------------------------------------------
def make_cems(year: int) -> Source:
    def fetch(tmp):
        path = cems.download_year(year)
        return path and (path, f"cds://{cems.DATASET}?year={year}&dataset_type={cems.DATASET_TYPE}&area={cems.AREA}")

    def load(con, rf):
        rows = [(*row, rf.source_id, rf.sha256) for row in cems.netcdf_rows(rf.path)]
        con.executemany("insert into raw.cems__fwi values (?, ?, ?, ?, ?, ?)", rows)
        return len(rows)

    return Source(f"cems_fwi_{year}", "CC-BY-4.0", f"system_version 4_1, année {year}", f"fwi_{year}.nc", fetch, load)


# --- Météo des forêts : un fichier par saison (séparateur variable selon l'année : détection auto) -----
MDF_URL = "https://meteofrance.s3.sbg.io.cloud.ovh.net/data/BULLETIN/MDF/mdf_{}.csv.gz"


def make_mdf(year: int) -> Source:
    return Source(f"meteo_forets_{year}", "Licence Ouverte 2.0 (catalogue data.gouv.fr ; absente du fichier)",
                  f"saison {year}", f"mdf_{year}.csv.gz", download(MDF_URL.format(year), f"mdf_{year}.csv.gz"),
                  lambda con, rf: load_csv(con, rf, "meteo_forets__bulletins"))


# --- COG INSEE 2026 -------------------------------------------------------------------------------------
COG_URL = "https://www.insee.fr/fr/statistiques/fichier/8740222/{}"
COG_FILES = {
    "cog_communes": ("v_commune_2026.csv", "insee_cog__communes",
                     ["typecom", "com", "reg", "dep", "ctcd", "arr", "tncc", "ncc", "nccenr", "libelle", "can", "comparent"]),
    "cog_communes_historique": ("v_commune_depuis_1943.csv", "insee_cog__communes_historique",
                                ["typecom", "com", "tncc", "ncc", "nccenr", "libelle", "date_debut", "date_fin"]),
    "cog_mouvements": ("v_mvt_commune_2026.csv", "insee_cog__mouvements",
                       ["mod", "date_eff", "typecom_av", "com_av", "tncc_av", "ncc_av", "nccenr_av", "libelle_av",
                        "typecom_ap", "com_ap", "tncc_ap", "ncc_ap", "nccenr_ap", "libelle_ap"]),
    "cog_departements": ("v_departement_2026.csv", "insee_cog__departements",
                         ["dep", "reg", "cheflieu", "tncc", "ncc", "nccenr", "libelle"]),
}


def make_cog(source_id: str) -> Source:
    name, table, _ = COG_FILES[source_id]
    return Source(source_id, "Licence Ouverte 2.0 (insee.fr ; absente du fichier)", "COG 2026", name,
                  download(COG_URL.format(name), name), lambda con, rf: load_csv(con, rf, table))


# --- IGN : ADMIN EXPRESS COG CARTO 2026 et BD TOPO Gironde (archives 7z, éditions figées) ------------
GEOPF = "https://data.geopf.fr/telechargement/download"
ADMINEXPRESS = ("ADMIN-EXPRESS-COG-CARTO", "ADMIN-EXPRESS-COG-CARTO_4-0__GPKG_LAMB93_FXX_2026-01-01")
BDTOPO = ("BDTOPO", "BDTOPO_3-5_TOUSTHEMES_GPKG_LAMB93_D033_2026-09-15")
IGN_LICENCE = "Licence Ouverte 2.0 (data.gouv.fr ; non confirmée dans le fichier)"


def ign_source(source_id: str, product: tuple[str, str], millesime: str, inserts: dict[str, str]) -> Source:
    """inserts : table raw -> requête de sélection sur le GeoPackage ({gpkg}) ; « ?, ? » = _source_id, _sha256."""
    name = f"{product[1]}.7z"

    def fetch(tmp):
        url = f"{GEOPF}/{product[0]}/{product[1]}/{name}"
        return (local_copy(source_id, name) or http_download(url, tmp / name, timeout=3600)), url

    def load(con, rf):
        import py7zr
        with tempfile.TemporaryDirectory(dir=rf.path.parent) as work, py7zr.SevenZipFile(rf.path) as z:
            gpkg = next(n for n in z.getnames() if n.endswith(".gpkg"))
            z.extract(work, targets=[gpkg])
            for table, select in inserts.items():
                con.execute(f"insert into raw.{table} {select.format(gpkg=Path(work) / gpkg)}",
                            [rf.source_id, rf.sha256])
        return sum(con.execute(f"select count(*) from raw.{t} where _sha256 = ?", [rf.sha256]).fetchone()[0]
                   for t in inserts)

    return Source(source_id, IGN_LICENCE, millesime, name, fetch, load, immutable=True)


# --- INSEE : hébergement touristique 2026 (Melodi) et populations légales 2023 ---------------------------
TOUR_URL = "https://api.insee.fr/melodi/file/DS_TOUR_CAP/DS_TOUR_CAP_2026_CSV_FR"
TOUR_COLS = ["geo", "geo_object", "activity", "unit_loc_ranking", "l_stay", "tour_measure", "freq",
             "obs_status", "time_period", "obs_value"]
POP_URL = "https://www.insee.fr/fr/statistiques/fichier/8680726/ensemble.zip"
POP_COM_COLS = ["reg", "région", "dep", "codarr", "codcan", "codcom", "com", "commune", "pmun", "pcap", "ptot"]
POP_DEP_COLS = ["reg", "région", "dep", "département", "nbarr", "nbcan", "nbcom", "pmun", "ptot"]


def load_pop(con, rf):
    return (from_zip("donnees_communes.csv", "insee_population__communes", delim="';'")(con, rf)
            + from_zip("donnees_departements.csv", "insee_population__departements", delim="';'")(con, rf))


DDL = [
    ddl_text("bdiff__incendies", BDIFF_COLS),
    """create table if not exists raw.cems__fwi (valid_date date, latitude double, longitude double,
         fwinx double, _source_id varchar not null, _sha256 varchar not null)""",
    ddl_text("meteo_forets__bulletins", ["date", "num_dep", "niveau_j1", "niveau_j2", "nom_dep", "dep_nom"]),
    *[ddl_text(table, cols) for _, table, cols in COG_FILES.values()],
    """create table if not exists raw.ign_admin_express__communes (code_insee varchar,
         code_insee_du_departement varchar, geom geometry, _source_id varchar not null, _sha256 varchar not null)""",
    """create table if not exists raw.ign_admin_express__departements (code_insee varchar, geom geometry,
         _source_id varchar not null, _sha256 varchar not null)""",
    """create table if not exists raw.ign_bdtopo__batiments (cleabs varchar, usage_1 varchar, centroide geometry,
         _source_id varchar not null, _sha256 varchar not null)""",
    """create table if not exists raw.ign_bdtopo__vegetation (cleabs varchar, nature varchar,
         date_modification varchar, geom geometry, _source_id varchar not null, _sha256 varchar not null)""",
    ddl_text("insee_tourisme__capacites", TOUR_COLS),
    ddl_text("insee_population__communes", POP_COM_COLS),
    ddl_text("insee_population__departements", POP_DEP_COLS),
]

CEMS_YEARS = range(2006, TODAY.year + 1)

SOURCES: list[Source] = [
    Source("bdiff", "CONTRADICTOIRE : Licence Ouverte 2.0 (data.gouv.fr) / reproduction limitée, sans "
           "modification (mentions légales) — O04", f"campagnes 2006-{BDIFF_FIN.year}, extraction du jour",
           "Incendies.csv", fetch_bdiff, load_bdiff),
    *[make_cog(sid) for sid in COG_FILES],
    *[make_mdf(y) for y in range(2024, TODAY.year + 1)],
    Source("insee_population", "Licence Ouverte 2.0 (insee.fr ; absente du fichier)", "recensement 2023",
           "ensemble.zip", download(POP_URL, "ensemble.zip"), load_pop),
    Source("insee_tourisme", "Licence Ouverte 2.0 (data.gouv.fr ; absente du fichier)",
           "2026, géographie 2026 (rechargé le 27/08/2026)", "DS_TOUR_CAP_2026_CSV_FR.zip",
           download(TOUR_URL, "DS_TOUR_CAP_2026_CSV_FR.zip", timeout=900),
           from_zip("DS_TOUR_CAP_2026_data.csv", "insee_tourisme__capacites", delim="';'")),
    # Bâtiments en service : identifiant, usage et centroïde seulement (minimisation, D27).
    ign_source("ign_bdtopo_d033", BDTOPO, "édition 2026-09-15", {
        "ign_bdtopo__batiments": "select cleabs, usage_1, st_force2d(st_centroid(geometrie)), ?, ? "
                                 "from st_read('{gpkg}', layer='batiment') where etat_de_l_objet = 'En service'",
        "ign_bdtopo__vegetation": "select cleabs, nature, cast(date_modification as varchar), st_force2d(geometrie), ?, ? "
                                  "from st_read('{gpkg}', layer='zone_de_vegetation')"}),
    ign_source("ign_admin_express", ADMINEXPRESS, "édition 2026-01-01", {
        "ign_admin_express__communes": "select code_insee, code_insee_du_departement, st_force2d(geometrie), ?, ? "
                                       "from st_read('{gpkg}', layer='commune') "
                                       "where code_insee_du_departement in ('33', '40')"}),
    # Départements voisins : excluent du rattachement les bâtiments hors Gironde (D33, D37).
    ign_source("ign_admin_express_departements", ADMINEXPRESS, "édition 2026-01-01", {
        "ign_admin_express__departements": "select code_insee, st_force2d(geometrie), ?, ? "
                                           "from st_read('{gpkg}', layer='departement') "
                                           "where code_insee in ('16', '17', '24', '33', '40', '47')"}),
    *[make_cems(y) for y in CEMS_YEARS],
]
