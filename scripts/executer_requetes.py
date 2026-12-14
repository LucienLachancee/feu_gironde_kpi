"""Exécute dbt/analyses/*.sql (compilées par dbt) et écrit docs/modele/requetes_resultats.md (généré)."""

import os
from pathlib import Path

import duckdb

ROOT = Path(__file__).resolve().parent.parent
COMPILED = ROOT / "dbt" / "target" / "compiled" / "feu_gironde" / "analyses"
OUT = ROOT / "docs" / "modele" / "requetes_resultats.md"


def fmt(v) -> str:
    if v is None:
        return "—"
    return f"{v:,.2f}".replace(",", " ") if isinstance(v, float) else str(v).replace("|", "/")


con = duckdb.connect(os.environ["FEU_DUCKDB_PATH"], read_only=True)
con.execute("load spatial")
out = ["# Requêtes à date et décisionnelles — résultats", "",
       "> Généré par `make requetes` depuis `dbt/analyses/*.sql`. Ne pas modifier à la main.", ""]
for compiled in sorted(COMPILED.glob("*.sql")):
    comment = [l[3:] for l in (ROOT / "dbt" / "analyses" / compiled.name).read_text().splitlines() if l.startswith("--")]
    rel = con.execute(compiled.read_text())
    cols, rows = [d[0] for d in rel.description], rel.fetchall()
    out += [f"## {comment[0].strip()}", "", f"`dbt/analyses/{compiled.name}`", ""]
    out += ["> " + l for l in comment[1:]] + ([""] if comment[1:] else [])
    out += ["| " + " | ".join(cols) + " |", "|" + "---|" * len(cols)]
    out += ["| " + " | ".join(fmt(v) for v in r) + " |" for r in rows] + [""]
OUT.write_text("\n".join(out))
print(f"[requetes] {OUT.relative_to(ROOT)} écrit")
