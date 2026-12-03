"""Wandelt die Rohfragen (tools/raw/*.json) in die App-Dateien um.

- mischt die Kategorien reihum, damit nicht 5 gleiche Fragen hintereinander kommen
  (die Reihenfolge ist danach fest),
- vergibt feste IDs (z. B. s1-07),
- schreibt Kaelteprofi/Resources/Questions/<datei>.json.

Aufruf: python tools/build_questions.py
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "tools" / "raw"
OUT = ROOT / "Kaelteprofi" / "Resources" / "Questions"

CATEGORIES = {
    "P": "Physikalische Grundlagen",
    "K": "Kältekreislauf",
    "KM": "Kältemittel & Umwelt",
    "V": "Verdichter",
    "W": "Wärmeübertrager",
    "E": "Expansionsorgane",
    "R": "Rohrleitungen & Löten",
    "EL": "Elektrik & Regelung",
    "S": "Sicherheit",
    "M": "Messen & Fehlersuche",
}
ORDER = list(CATEGORIES)

STAGES = [
    ("stage1.json", "stufe1_azubi", "s1"),
    ("stage2.json", "stufe2_junggeselle", "s2"),
    ("stage3.json", "stufe3_monteur", "s3"),
    ("stage4.json", "stufe4_obermonteur", "s4"),
]


def interleave(items):
    by_cat = {c: [q for q in items if q["c"] == c] for c in ORDER}
    result = []
    while any(by_cat.values()):
        for c in ORDER:
            if by_cat[c]:
                result.append(by_cat[c].pop(0))
    return result


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for raw_name, out_name, prefix in STAGES:
        raw = json.loads((RAW / raw_name).read_text(encoding="utf-8"))
        unknown = {q["c"] for q in raw} - set(CATEGORIES)
        if unknown:
            raise SystemExit(f"{raw_name}: unbekannte Kategorie {unknown}")
        final = []
        for i, q in enumerate(interleave(raw), start=1):
            final.append({
                "id": f"{prefix}-{i:02d}",
                "category": CATEGORIES[q["c"]],
                "question": q["q"],
                "correct": q["a"],
                "wrong": q["w"],
                "explanation": q["e"],
            })
        (OUT / f"{out_name}.json").write_text(
            json.dumps(final, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        print(f"{out_name}.json: {len(final)} Fragen")


if __name__ == "__main__":
    main()
