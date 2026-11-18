"""Écrit docs/dictionnaire_donnees.md (généré) depuis dbt/target/manifest.json et catalog.json :
pour chaque table, description, propriétaire, source, sensibilité, tables amont (lineage) ; pour
chaque colonne, type réel, description et tests. On corrige les YAML dbt, jamais ce fichier."""

import json
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TARGET = ROOT / "dbt" / "target"
LAYERS = {"marts": "Marts (étoile et marts Q1-Q4)", "intermediate": "Intermédiaire (consolidation)",
          "staging": "Staging (une table source, sans jointure)", "seeds": "Seeds (correspondances)"}

manifest = json.loads((TARGET / "manifest.json").read_text())["nodes"]
catalog = json.loads((TARGET / "catalog.json").read_text())["nodes"]


def cell(text) -> str:
    return " ".join(str(text or "").split()).replace("|", "/") or "—"


tests = defaultdict(list)  # (table, colonne) -> tests
for t in (n for n in manifest.values() if n["resource_type"] == "test"):
    name = (t.get("test_metadata") or {}).get("name") or t["name"]
    tests[(t.get("attached_node"), t.get("column_name"))].append(f"{name} ({t['config']['severity'].lower()})")

out = ["# Dictionnaire de données", "",
       "> Généré par `make docs` depuis les artefacts dbt. Grains et additivité : `docs/modele/etoile.md` ; "
       "caractère personnel champ par champ : `docs/minimisation.md` ; lineage graphique : `make docs-serve`. "
       "Tests : `error` = bloque, `warn` = alerte.", ""]
by_layer = defaultdict(list)
for n in manifest.values():
    if n["resource_type"] in ("model", "seed"):
        by_layer["seeds" if n["resource_type"] == "seed" else n["original_file_path"].split("/")[1]].append(n)
for layer, title in LAYERS.items():
    out += [f"## {title}", ""]
    for n in sorted(by_layer[layer], key=lambda x: x["name"]):
        meta = n["config"].get("meta") or {}
        upstream = [u.split(".")[-1] for u in n.get("depends_on", {}).get("nodes", [])]
        cols = sorted((catalog.get(n["unique_id"]) or {}).get("columns", {}).values(), key=lambda c: c["index"])
        out += [f"### {n['name']}", "", cell(n["description"]), "",
                f"- Propriétaire : {cell(meta.get('owner'))} · Source : {cell(meta.get('source'))} · "
                f"Sensibilité : {cell(meta.get('sensibilite'))}",
                f"- Amont : {', '.join(upstream) or '—'}", "",
                "| Colonne | Type | Description | Tests |", "|---|---|---|---|"]
        for c in cols:
            desc = (n["columns"].get(c["name"]) or {}).get("description") or "**non documentée**"
            out.append(f"| `{c['name']}` | {c['type']} | {cell(desc)} | "
                       f"{cell(', '.join(sorted(tests[(n['unique_id'], c['name'])])))} |")
        out.append("")
(ROOT / "docs" / "dictionnaire_donnees.md").write_text("\n".join(out))
print(f"[dictionnaire] {sum(map(len, by_layer.values()))} tables écrites")
