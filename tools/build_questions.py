"""Wandelt die Rohfragen (tools/raw/*.json) in die App-Dateien um.

Stufen (stage1..4.json):
- Kategorien reihum mischen (danach feste Reihenfolge), IDs wie s1-07,
- Tipp aus tools/raw/tips.json übernehmen (gleiche Reihenfolge wie die Rohdatei).

Prüfungen (exam1..4.json, je 10 Fragen pro Kategorie):
- 5 Sätze à 20 Fragen, jeder Satz enthält 2 Fragen je Kategorie,
- IDs wie p1-3-14 (Prüfung 1, Satz 3, Frage 14).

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
EXAMS = [
    ("exam1.json", "pruefung1_azubi", "p1"),
    ("exam2.json", "pruefung2_junggeselle", "p2"),
    ("exam3.json", "pruefung3_monteur", "p3"),
    ("exam4.json", "pruefung4_obermonteur", "p4"),
]
SETS = 5
PER_CAT_PER_SET = 2


def interleave(items):
    by_cat = {c: [q for q in items if q["c"] == c] for c in ORDER}
    result = []
    while any(by_cat.values()):
        for c in ORDER:
            if by_cat[c]:
                result.append(by_cat[c].pop(0))
    return result


def check_categories(name, raw):
    unknown = {q["c"] for q in raw} - set(CATEGORIES)
    if unknown:
        raise SystemExit(f"{name}: unbekannte Kategorie {unknown}")


def entry(qid, q, tip=None):
    d = {
        "id": qid,
        "category": CATEGORIES[q["c"]],
        "question": q["q"],
        "correct": q["a"],
        "wrong": q["w"],
        "explanation": q["e"],
    }
    if tip:
        d["tip"] = tip
    return d


def write(name, data, label):
    (OUT / f"{name}.json").write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{name}.json: {len(data)} {label}")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    tips = json.loads((RAW / "tips.json").read_text(encoding="utf-8"))

    for raw_name, out_name, prefix in STAGES:
        raw = json.loads((RAW / raw_name).read_text(encoding="utf-8"))
        check_categories(raw_name, raw)
        stage_tips = tips.get(raw_name, [])
        if len(stage_tips) != len(raw):
            raise SystemExit(f"{raw_name}: {len(stage_tips)} Tipps für {len(raw)} Fragen")
        for q, t in zip(raw, stage_tips):
            q["_tip"] = t
        final = [entry(f"{prefix}-{i:02d}", q, q["_tip"])
                 for i, q in enumerate(interleave(raw), start=1)]
        write(out_name, final, "Fragen")

    for raw_name, out_name, prefix in EXAMS:
        raw = json.loads((RAW / raw_name).read_text(encoding="utf-8"))
        check_categories(raw_name, raw)
        by_cat = {c: [q for q in raw if q["c"] == c] for c in ORDER}
        for c, lst in by_cat.items():
            if len(lst) != SETS * PER_CAT_PER_SET:
                raise SystemExit(f"{raw_name}: Kategorie {c} hat {len(lst)} statt {SETS * PER_CAT_PER_SET} Fragen")
        final = []
        for s in range(SETS):
            set_items = []
            for k in range(PER_CAT_PER_SET):
                for c in ORDER:
                    set_items.append(by_cat[c][s * PER_CAT_PER_SET + k])
            for i, q in enumerate(set_items, start=1):
                final.append(entry(f"{prefix}-{s + 1}-{i:02d}", q))
        write(out_name, final, "Prüfungsfragen")


if __name__ == "__main__":
    main()
