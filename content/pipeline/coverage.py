"""Prints how many words each language has per batch file, so gaps between languages stand out.

Run from the repo root:  python3 -I content/pipeline/coverage.py
"""
import json
from pathlib import Path

WORDS = Path(__file__).resolve().parents[1] / "words"
LANGS = ["ru", "en", "de", "fr", "es", "it"]


def batch(name: str) -> str:
    return name.removesuffix(".json")


table: dict[str, dict[str, int]] = {}
for lang in LANGS:
    for path in sorted((WORDS / lang).glob("*.json")):
        n = sum(1 for e in json.loads(path.read_text(encoding="utf-8").replace("{A}", "")) if not e.get("skip"))
        table.setdefault(batch(path.name), {})[lang] = table.get(batch(path.name), {}).get(lang, 0) + n

print(f"{'batch':<28}" + "".join(f"{l:>6}" for l in LANGS))
totals = dict.fromkeys(LANGS, 0)
for b in sorted(table):
    row = table[b]
    for l in LANGS:
        totals[l] += row.get(l, 0)
    print(f"{b:<28}" + "".join(f"{row.get(l, '-'):>6}" for l in LANGS))
print(f"{'total':<28}" + "".join(f"{totals[l]:>6}" for l in LANGS))
