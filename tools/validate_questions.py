"""Prüft die Fragendateien der App. Läuft lokal und im GitHub-Build.

Regeln:
- 4 Stufen mit je genau 50 Fragen
- eindeutige IDs, keine doppelten Fragetexte
- mindestens 6 verschiedene falsche Antworten je Frage
- die richtige Antwort steht nicht unter den falschen
- Erklärung und Kategorie vorhanden
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DIR = ROOT / "Kaelteprofi" / "Resources" / "Questions"
FILES = ["stufe1_azubi", "stufe2_junggeselle", "stufe3_monteur", "stufe4_obermonteur"]
PER_STAGE = 50
MIN_WRONG = 6

errors = []
ids = set()
texts = set()
total = 0

for name in FILES:
    path = DIR / f"{name}.json"
    if not path.exists():
        errors.append(f"{name}: Datei fehlt")
        continue
    data = json.loads(path.read_text(encoding="utf-8"))
    if len(data) != PER_STAGE:
        errors.append(f"{name}: {len(data)} statt {PER_STAGE} Fragen")
    for q in data:
        total += 1
        qid = q.get("id", "?")
        for key in ("id", "category", "question", "correct", "wrong", "explanation"):
            if not q.get(key):
                errors.append(f"{qid}: Feld '{key}' fehlt oder leer")
        if qid in ids:
            errors.append(f"{qid}: doppelte ID")
        ids.add(qid)
        text = q.get("question", "").strip().lower()
        if text in texts:
            errors.append(f"{qid}: doppelte Frage")
        texts.add(text)
        wrong = [w.strip() for w in q.get("wrong", [])]
        if len(set(wrong)) < MIN_WRONG:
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

print(f"OK: {total} Fragen in {len(FILES)} Stufen geprüft.")
