# Anleitung für den Betrieb: Job endet mit CC 0004

Übungsbeispiel. In einem Unternehmen gelten die eigenen Betriebsanweisungen.

## Schritt für Schritt

1. **Return Code prüfen.** `CC 0004` heißt: Der Lauf war in Ordnung, aber es gibt Ablehnungen.
2. **Abgleich prüfen.** In `SYSOUT` muss `ABGLEICH OK` stehen. Angenommen und abgelehnt müssen zusammen den Eingang ergeben.
3. **Ablehnungen ansehen.** Die Ausgabe `ABLEHN` zeigt ID, Karte, Betrag und Grund.
4. **Zuständige informieren.** Siehe Tabelle.
5. **Dokumentieren.** Ergebnis und offene IDs im Ticket festhalten.

| Grund | Wer klärt das? | Frage |
|---|---|---|
| 100 | Stammdaten | Fehlt die Karte, oder ist die Nummer falsch? |
| 102 | Fachbereich | Ist die Ablehnung richtig, oder muss das Limit geprüft werden? |
| 103 | Fachbereich | Gibt es schon eine neue Karte? |

Eine Ablehnung ist nicht automatisch ein Fehler im Programm. Oft hat das Programm richtig gearbeitet.

## Darf man den Job neu starten?

**Nicht ohne Prüfung.** Zwei Transaktionen wurden schon angenommen. Ein kompletter Neustart kann sie doppelt buchen.

Das Übungsprogramm speichert nichts dauerhaft. Im Vorbild `CBTRN02C` ist das Risiko aber echt: Es erhöht zuerst die Salden und schreibt danach die Transaktion ([Zeilen 440 bis 442](https://github.com/aws-samples/aws-mainframe-modernization-carddemo/blob/main/app/cbl/CBTRN02C.cbl#L440-L442)). Vorher prüft es nicht, ob die Transaktion schon gebucht wurde.

**Besser:**

1. Klären, welche Transaktionen schon gebucht sind
2. Nur die abgelehnten Transaktionen nach der Klärung neu einreichen
3. Bei unklarem Stand stoppen und eskalieren

## Musterticket

> **Betreff:** TRANFEHL beendet mit CC 0004, 4 Ablehnungen
>
> **Auswirkung:** Von 6 Transaktionen (235,01) wurden 2 angenommen (150,00) und 4 abgelehnt (85,01). Der Abgleich ist in Ordnung.
>
> **Befund:** T002: Karte K009 unbekannt. T004: Limit um 0,01 überschritten. T005: Karte abgelaufen. T006: Limit überschritten und Karte abgelaufen.
>
> **Maßnahme:** Kein Neustart. T002 an Stammdaten, T004 bis T006 an den Fachbereich.
>
> **Erledigt, wenn:** Jede der 4 Transaktionen ist geklärt und das Ergebnis dokumentiert.

[Zurück zum Projekt](../README.md)
