# Mainframe-Praxisprojekt: Transaktionen prüfen und Ablehnungen bearbeiten

[![Tests](https://github.com/zukui1984/mainframe-transaktionspruefung/actions/workflows/tests.yml/badge.svg)](https://github.com/zukui1984/mainframe-transaktionspruefung/actions/workflows/tests.yml)

Übungsprojekt aus Sicht des **Application Supports**: Ein COBOL-Batchjob endet mit `CC 0004`, weil Transaktionen abgelehnt wurden. Was ist passiert, wer muss informiert werden, und darf der Job neu gestartet werden?

**Technik:** COBOL, JCL, z/OS (IBM Z Xplore), VS Code mit Zowe Explorer, GnuCOBOL, GitHub Actions

## Worum geht es?

Das Programm prüft Kartenzahlungen und nimmt sie an oder lehnt sie ab. Am Ende gleicht es Anzahl und Beträge ab.

```mermaid
flowchart LR
    A[KONTEN<br/>Limit und Ablaufdatum] --> P[TRANPRF<br/>Transaktionen prüfen]
    B[TRANS<br/>neue Transaktionen] --> P
    P --> C[SYSOUT<br/>Ergebnis und Abgleich]
    P --> D[ABLEHN<br/>Ablehnungen mit Grund]
    P -->|nur bei RC 4| E[MELDUNG<br/>Hinweis für den Betrieb]
```

## Prüfregeln

| Code | Bedeutung |
|---|---|
| 100 | Karte ist nicht bekannt |
| 102 | Limit überschritten (genau am Limit ist erlaubt) |
| 103 | Karte ist abgelaufen |

| Return Code | Bedeutung |
|---|---|
| 0 | Alles angenommen |
| 4 | Lauf in Ordnung, aber es gibt Ablehnungen zu prüfen |
| 8 | Der Abgleich stimmt nicht |

## Dateien

| Datei | Inhalt |
|---|---|
| [`cobol/TRANPRF.cbl`](cobol/TRANPRF.cbl) | Das Prüfprogramm |
| [`jcl/TRANFEHL.jcl`](jcl/TRANFEHL.jcl) | Job mit fehlerhaften Transaktionen |
| [`jcl/TRANOK.jcl`](jcl/TRANOK.jcl) | Vergleichslauf ohne Fehler |
| [`docs/BETRIEB.md`](docs/BETRIEB.md) | Anleitung für den Betrieb, Musterticket und Neustart |
| [`tests/`](tests) | Vier automatische Testfälle |

## Ergebnis von `TRANFEHL`

```text
EINGANG    006      235,01
ANGENOMMEN 002      150,00
ABGELEHNT  004       85,01
ABGLEICH OK
```

**Liste der Ablehnungen (`ABLEHN`):**

```text
T002  K009       25,00   GRUND: 100
T004  K002        0,01   GRUND: 102
T005  K003       40,00   GRUND:     103
T006  K004       20,00   GRUND: 102 103
```

- **T003 und T004:** T003 erreicht genau das Limit von 500,00 und wird angenommen. Danach ist schon 1 Cent zu viel.
- **T006:** Hier gibt es zwei Gründe. Beide werden angezeigt.

## Tests auf z/OS (IBM Z Xplore)

| Test | Ergebnis |
|---|---|
| `TRANFEHL` | `CC 0004`, 4 Ablehnungen, Schritt `MELDUNG` läuft |
| `TRANOK` | `CC 0000`, keine Ablehnung, Schritt `MELDUNG` läuft nicht |
| `TRANFEHL` mit 1 Cent mehr Limit für K002 | `CC 0004`, nur noch 3 Ablehnungen, T004 wird angenommen |

**1. Programm und Jobs mit der Zowe CLI hochladen**

<img src="bilder/1-upload.gif" width="800" alt="Upload von COBOL und JCL mit der Zowe CLI">

**2. Beide Jobs starten: `TRANFEHL` endet mit CC 0004, `TRANOK` mit CC 0000**

<img src="bilder/2-submit.gif" width="800" alt="Jobs TRANFEHL und TRANOK starten">

**3. Grenztest: Limit von K002 um 1 Cent erhöhen**

T004 liegt jetzt genau am Limit und wird angenommen.

<img src="bilder/3-eigener-test.gif" width="800" alt="Grenztest mit geändertem Limit">

## Automatische Tests

Bei jeder Änderung übersetzt GitHub Actions das Programm mit GnuCOBOL und prüft vier Fälle. Dafür wird kein Mainframe benötigt. Verglichen werden Return Code, Ausgabe und Ablehnungen.

| Testfall | Was wird geprüft? | Return Code |
|---|---|---|
| `ablehnungen` | Gleiche Daten wie `TRANFEHL` | 4 |
| `alles-ok` | Gleiche Daten wie `TRANOK` | 0 |
| `grenze-1-cent` | Limit um 1 Cent höher, T004 wird angenommen | 4 |
| `leere-datei` | Keine Transaktionen vorhanden | 0 |

**Finden die Tests einen Fehler?** Zur Probe wurde im Programm `>` durch `>=` ersetzt. Dann wird eine Zahlung genau am Limit falsch abgelehnt. Drei von vier Tests schlagen fehl.

**Bekannte Grenze:** Eine leere Datei endet mit Return Code 0. Im echten Betrieb kann eine leere Datei aber bedeuten, dass eine Lieferung fehlt. Das müsste der Fachbereich entscheiden.

GnuCOBOL ersetzt den Test auf z/OS nicht. Es findet Fehler in der Programmlogik früher, aber keine Fehler in JCL oder Berechtigungen.

## Vorbild und Unterschied

Die Regeln stammen aus dem Programm [`CBTRN02C`](https://github.com/aws-samples/aws-mainframe-modernization-carddemo/blob/main/app/cbl/CBTRN02C.cbl) der öffentlichen Demoanwendung AWS CardDemo. Mein Programm ist eine kleine, vereinfachte Version.

**Verbesserung:** Im Original gibt es nur ein Feld für den Ablehnungsgrund. Ist das Limit überschritten **und** die Karte abgelaufen, überschreibt Code 103 den Code 102. Der erste Grund geht verloren. `TRANPRF` speichert beide Gründe.

## Einsatz von KI

Idee, Code und Texte sind mit Unterstützung von KI entstanden. Die Jobs habe ich selbst auf z/OS ausgeführt und die Ergebnisse geprüft. Alle Testdaten sind erfunden.

## Über mich

Nicky Kosasih, fast sechs Jahre Erfahrung im Application Support.
Weitere Projekte: [Fehleranalyse in einem COBOL-Batchjob](https://github.com/zukui1984/mainframe-batch-analyse) und [Batchjobs automatisch prüfen](https://github.com/zukui1984/mainframe-job-check)
