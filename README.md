# Kältequiz – App „Kälteprofi“

iPhone-Quiz-App zur Kältetechnik. 200 Stufenfragen in vier Stufen und 400 Prüfungsfragen, jede Frage hat 4 Antworten, genau eine davon ist richtig. Keine Frage kommt im Spiel doppelt vor.

| Stufe | Titel | Schwierigkeit | Fragen |
|---|---|---|---|
| 1 | Azubi | Sehr leicht | 50 |
| 2 | Junggeselle | Leicht | 50 |
| 3 | Monteur | Normal | 50 |
| 4 | Obermonteur | Schwer | 50 |

## Spielregeln

- Die Fragen einer Stufe kommen immer in derselben Reihenfolge. Die Antworten werden jedes Mal neu gemischt.
- Richtige Antwort: grün. Falsche Antwort: rot, dazu wird die richtige Antwort grün markiert und erklärt.
- Weiter geht es erst nach Tippen auf **Weiter**. Es gibt kein Zeitlimit.
- Falsch beantwortete Fragen kommen nach den 50 Fragen in die **Runde der Schande**. Die richtige Antwort bleibt, die falschen Antworten werden ausgetauscht. Die Runde dauert, bis alle Fragen richtig beantwortet sind.
- Danach folgt die **Abschlussprüfung** (bei Stufe 4 die **Meisterprüfung**): 20 etwas schwerere Fragen aus der Stufe. Bestanden ist sie nur, wenn alle 20 richtig sind. Ob eine Antwort stimmt, zeigt erst die Auswertung am Ende, mit Erklärungen. Jeder neue Versuch bringt einen komplett anderen Fragensatz (5 Sätze je Stufe, danach wieder von vorn mit neu gemischten Antworten). Erst nach bestandener Prüfung wird man befördert.
- **Coins:** **+10** für richtig im ersten Versuch, **+5** mit Werkzeug, **+5** in der Runde der Schande, **−5** für jede falsche Antwort, **+150** für eine bestandene Prüfung. Das Guthaben fällt nie unter 0.
- **Würth:** Mit den Coins kauft man im Kleiderschrank 10 Teile Arbeitskleidung für das Männchen (startet in Unterhose) und im Werkzeugeimer 12 Werkzeuge. Werkzeuge sind Joker mit steigenden Fähigkeiten (je teurer, desto stärker): falsche Antworten streichen, Tipp, Zweite Chance, Schutz und Kombinationen davon; der elektronische Lecksucher zeigt die Lösung (0 Coins). Jedes Werkzeug geht einmal pro Stufe, höchstens 1 pro Frage, in der Runde der Schande gar nicht. In der Prüfung sind höchstens 2 Streich-Werkzeuge erlaubt (nicht der Lecksucher); dort wirkt nur das Streichen, danach sind sie verbraucht.
- Der Spielstand wird nach jeder Antwort gespeichert. In den Einstellungen kann er zusätzlich als Datei exportiert und wieder importiert werden.
- In den Einstellungen gibt es einen Schalter für Hell und Dunkel. Der Dunkelmodus ist dunkelgrau, nicht schwarz.
- Faltbares iPhone: Auf dem Innendisplay läuft die App hoch und quer, auf dem Außendisplay nur hochkant.

## IPA herunterladen

Bei jedem Push auf `main` baut GitHub Actions eine **unsignierte** IPA und veröffentlicht sie unter **Releases**.

## Installation mit Sideloadly (Windows)

1. iTunes und iCloud **direkt von apple.com** installieren, nicht die Versionen aus dem Microsoft Store.
2. Sideloadly von sideloadly.io installieren.
3. Das iPhone per USB anschließen und dem Computer vertrauen.
4. Die `Kaelteprofi.ipa` aus dem neuesten Release in Sideloadly ziehen, deine Apple-ID eintragen und auf **Start** klicken.
5. Auf dem iPhone: **Einstellungen → Datenschutz & Sicherheit → Entwicklermodus** einschalten und neu starten. Danach unter **Einstellungen → Allgemein → VPN & Geräteverwaltung** deiner Apple-ID vertrauen.

Mit einer kostenlosen Apple-ID läuft die App nach 7 Tagen ab. Dann die IPA einfach erneut mit Sideloadly aufspielen. Den Spielstand behältst du, solange du die App vorher **nicht löschst**.

## Projektaufbau

```
project.yml                     XcodeGen-Projektdefinition
Kaelteprofi/App                 App-Einstieg, Ausrichtung (faltbares iPhone)
Kaelteprofi/Model               Fragen, Spielstand, Spiellogik
Kaelteprofi/Views               Oberfläche (SwiftUI)
Kaelteprofi/Resources/Questions Fragen je Stufe (wird erzeugt)
tools/raw                       Rohfragen, Prüfungsfragen und Tipps zum Bearbeiten
tools/build_questions.py        erzeugt die Fragendateien aus tools/raw
tools/validate_questions.py     prüft die Fragen (läuft auch im Build)
tools/make_icon.py              erzeugt das App-Icon
```

### Fragen bearbeiten

1. Stufenfragen in `tools/raw/stageN.json` bearbeiten (mindestens 6 falsche Antworten, Tipp in `tools/raw/tips.json` an gleicher Position). Prüfungsfragen in `tools/raw/examN.json` (10 je Kategorie, mindestens 3 falsche Antworten).
2. `python tools/build_questions.py` ausführen.
3. Mit `python tools/validate_questions.py` prüfen und dann pushen.

> Die Fragen wurden von einer KI erstellt und müssen vor dem ernsthaften Einsatz von einer Fachperson geprüft werden.
