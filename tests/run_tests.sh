#!/bin/bash
# Testet TRANPRF ohne Mainframe. Das Programm wird mit GnuCOBOL uebersetzt.
# Jeder Ordner ist ein Testfall: konten.txt, trans.txt und erwartet.txt
cd "$(dirname "$0")" || exit 1
ARBEIT=$(mktemp -d)
FEHLER=0

cobc -x -std=ibm -o "$ARBEIT/TRANPRF" ../cobol/TRANPRF.cbl || exit 1

# Auf dem Mainframe ist jeder Satz genau 80 Zeichen lang, ohne Zeilenende
auf_80_zeichen() {
  tr -d '\r' < "$1" | while read -r zeile || [ -n "$zeile" ]; do printf '%-80s' "$zeile"; done
}

for ordner in */; do
  fall=${ordner%/}
  auf_80_zeichen "$fall/konten.txt" > "$ARBEIT/konten"
  auf_80_zeichen "$fall/trans.txt"  > "$ARBEIT/trans"
  rm -f "$ARBEIT/ablehn"

  # DD_KONTEN ersetzt hier die DD-Karte KONTEN aus der JCL
  DD_KONTEN="$ARBEIT/konten" DD_TRANS="$ARBEIT/trans" DD_ABLEHN="$ARBEIT/ablehn" \
    "$ARBEIT/TRANPRF" > "$ARBEIT/sysout"
  rc=$?

  # Return Code, Ausgabe und Ablehnungen in eine Datei schreiben
  { echo "RC $rc"; cat "$ARBEIT/sysout"; fold -w 80 "$ARBEIT/ablehn"; echo; } \
    | sed 's/ *$//' | sed '/^$/d' > "$ARBEIT/ergebnis"

  if diff <(tr -d '\r' < "$fall/erwartet.txt") "$ARBEIT/ergebnis"; then
    echo "OK      $fall"
  else
    echo "FEHLER  $fall (links erwartet, rechts Ergebnis)"
    FEHLER=1
  fi
done

rm -rf "$ARBEIT"
exit $FEHLER
