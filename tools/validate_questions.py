"""Prüft die Fragendateien der App. Läuft lokal und im GitHub-Build.

Stufen: 4 × 50 Fragen, mindestens 6 verschiedene falsche Antworten, Tipp vorhanden.
Prüfungen: 4 × 100 Fragen (5 Sätze à 20), mindestens 3 falsche Antworten.
Für alle: eindeutige IDs, keine Frage doppelt im ganzen Spiel,
richtige Antwort nicht unter den falschen, Erklärung und Kategorie vorhanden.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DIR = ROOT / "Kaelteprofi" / "Resources" / "Questions"
GROUPS = [
    (["stufe1_azubi", "stufe2_junggeselle", "stufe3_monteur", "stufe4_obermonteur"], 50, 6, True),
    (["pruefung1_azubi", "pruefung2_junggeselle", "pruefung3_monteur", "pruefung4_obermonteur"], 100, 3, False),
]

errors = []
ids = set()
texts = {}
total = 0


def norm(t):
    return re.sub(r"[^a-zäöüß0-9]", "", t.lower())


for files, per_file, min_wrong, need_tip in GROUPS:
    for name in files:
        path = DIR / f"{name}.json"
        if not path.exists():
            errors.append(f"{name}: Datei fehlt")
            continue
        data = json.loads(path.read_text(encoding="utf-8"))
        if len(data) != per_file:
            errors.append(f"{name}: {len(data)} statt {per_file} Fragen")
        for q in data:
            total += 1
            qid = q.get("id", "?")
            for key in ("id", "category", "question", "correct", "wrong", "explanation"):
                if not q.get(key):
                    errors.append(f"{qid}: Feld '{key}' fehlt oder leer")
            if need_tip and not q.get("tip"):
                errors.append(f"{qid}: Tipp fehlt")
            if qid in ids:
                errors.append(f"{qid}: doppelte ID")
            ids.add(qid)
            t = norm(q.get("question", ""))
            if t in texts:
                errors.append(f"{qid}: Frage doppelt (auch {texts[t]})")
            texts[t] = qid
            wrong = [w.strip() for w in q.get("wrong", [])]
            if len(set(wrong)) < min_wrong:
                errors.append(f"{qid}: nur {len(set(wrong))} verschiedene falsche Antworten")
            if len(set(wrong)) != len(wrong):
                errors.append(f"{qid}: doppelte falsche Antwort")
            if q.get("correct", "").strip() in wrong:
                errors.append(f"{qid}: richtige Antwort steht auch bei den falschen")

if errors:
    print("FEHLER in den Fragen:")
    for e in errors:
        print("  -", e)
    sys.exit(1)

print(f"OK: {total} Fragen geprüft (200 Stufenfragen, 400 Prüfungsfragen).")
