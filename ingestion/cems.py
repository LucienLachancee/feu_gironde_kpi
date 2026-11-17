"""Copernicus CEMS : FWI historique (réanalyse ERA5), une requête par année, emprise Gironde + Landes.

File d'attente parfois très longue (O06, O10) : l'identifiant de chaque requête est mémorisé
(fichier .pending) et réutilisé au lancement suivant, sans resoumission ; l'attente totale est
plafonnée par CEMS_MAX_WAIT (secondes). Clé : CDSAPI_URL / CDSAPI_KEY ou ~/.cdsapirc, jamais dans
le dépôt ; sans clé, la source est indisponible et le pipeline continue.
"""

from __future__ import annotations

import datetime as dt
import os
import time
from pathlib import Path

DATASET = "cems-fire-historical-v1"
DATASET_TYPE = "consolidated_dataset"
AREA = [45.75, -1.5, 43.25, 0.5]  # nord, ouest, sud, est
CACHE_DIR = Path(__file__).resolve().parent.parent / "data" / "raw" / "_cache" / "cems_fwi"
MAX_WAIT = int(os.environ.get("CEMS_MAX_WAIT", "900"))
_deadline = time.time() + MAX_WAIT
_client = None


def credentials() -> tuple[str, str] | None:
    if os.environ.get("CDSAPI_URL") and os.environ.get("CDSAPI_KEY"):
        return os.environ["CDSAPI_URL"], os.environ["CDSAPI_KEY"]
    rc = Path(os.environ.get("CDSAPI_RC", "~/.cdsapirc")).expanduser()
    cfg = dict(line.split(":", 1) for line in rc.read_text().splitlines() if ":" in line) if rc.exists() else {}
    cfg = {k.strip(): v.strip() for k, v in cfg.items()}
    return (cfg["url"], cfg["key"]) if {"url", "key"} <= cfg.keys() else None


def client():
    global _client
    if _client is None:
        from ecmwf.datastores import Client
        url, key = credentials()
        _client = Client(url=url, key=key, progress=False, maximum_tries=3)
    return _client


def _nc(year: int) -> Path:
    return CACHE_DIR / f"fwi_{year}_{DATASET_TYPE}.nc"


def _submit(year: int) -> str:
    """Identifiant de la requête de l'année : celui mémorisé, sinon une nouvelle soumission."""
    pending = CACHE_DIR / f"fwi_{year}_{DATASET_TYPE}.pending"
    if not pending.exists():
        CACHE_DIR.mkdir(parents=True, exist_ok=True)
        request = {"product_type": ["reanalysis"], "variable": ["fire_weather_index"],
                   "dataset_type": DATASET_TYPE, "system_version": ["4_1"], "year": [str(year)],
                   "month": [f"{m:02d}" for m in range(1, 13)], "day": [f"{d:02d}" for d in range(1, 32)],
                   "grid": "0.25/0.25", "data_format": "netcdf", "area": AREA}
        pending.write_text(client().submit(DATASET, request).request_id)
    return pending.read_text().strip()


def _cached(year: int) -> bool:
    # Année passée : définitive. Année en cours : rafraîchie au plus tous les 7 jours.
    p = _nc(year)
    return p.exists() and (year < dt.date.today().year or time.time() - p.stat().st_mtime < 7 * 86400)


def prepare(years) -> None:
    """Soumet d'un coup les années manquantes : la file les traite en parallèle."""
    if credentials() is not None:
        for y in years:
            if not _cached(y):
                _submit(y)


def download_year(year: int) -> Path | None:
    """NetCDF de l'année ; None sans clé ; TimeoutError si la file dépasse CEMS_MAX_WAIT."""
    if _cached(year):
        return _nc(year)
    if credentials() is None:
        return None
    remote = client().get_remote(_submit(year))
    while remote.status != "successful":
        if remote.status in ("failed", "rejected", "dismissed", "deleted"):
            (CACHE_DIR / f"fwi_{year}_{DATASET_TYPE}.pending").unlink(missing_ok=True)
            raise RuntimeError(f"requête CEMS {year} : {remote.status}")
        if time.time() > _deadline:
            raise TimeoutError(f"requête {remote.request_id} en file après {MAX_WAIT}s ; reprise au prochain make ingest")
        time.sleep(15)
    part = _nc(year).with_suffix(".part")
    remote.download(str(part))
    part.rename(_nc(year))
    (CACHE_DIR / f"fwi_{year}_{DATASET_TYPE}.pending").unlink(missing_ok=True)
    return _nc(year)


def netcdf_rows(path: Path):
    """(date, latitude, longitude, fwi) pour chaque maille et chaque jour du NetCDF."""
    import h5netcdf
    import numpy as np

    with h5netcdf.File(path, "r") as f:
        times, lats, lons, fwi = (f[v][:] for v in ("valid_time", "latitude", "longitude", "fwinx"))
    for ti, t in enumerate(times):
        day = dt.datetime.fromtimestamp(int(t), dt.timezone.utc).date()
        for yi, lat in enumerate(lats):
            for xi, lon in enumerate(lons):
                v = fwi[ti, yi, xi]
                yield day, float(round(lat, 4)), float(round(lon, 4)), None if np.isnan(v) else float(v)
