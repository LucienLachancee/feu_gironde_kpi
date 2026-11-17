"""Point d'entrée : `python -m ingestion.run [source_id ...]` (toutes les sources par défaut)."""

import sys

from ingestion import cems
from ingestion.common import connect, ingest_source
from ingestion.sources import CEMS_YEARS, DDL, SOURCES

wanted = sys.argv[1:]
con = connect(DDL)
cems.prepare([y for y in CEMS_YEARS if not wanted or f"cems_fwi_{y}" in wanted])
for source in SOURCES:
    if not wanted or source.source_id in wanted:
        ingest_source(con, source)
con.close()
