      *----------------------------------------------------------------
      * TRANPRF: Transaktionen pruefen, annehmen oder ablehnen
      * Vorbild: Pruefregeln aus CBTRN02C (AWS CardDemo), vereinfacht
      *----------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRANPRF.

       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SPECIAL-NAMES.
           DECIMAL-POINT IS COMMA.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
      * Die Namen nach ASSIGN TO sind die DD-Namen in der JCL
           SELECT KONTEN-DATEI   ASSIGN TO KONTEN.
           SELECT TRANS-DATEI    ASSIGN TO TRANS.
           SELECT ABLEHN-DATEI   ASSIGN TO ABLEHN.

       DATA DIVISION.
       FILE SECTION.
       FD  KONTEN-DATEI RECORDING MODE F.
       01  KONTEN-SATZ.
           05  K-KARTE          PIC X(4).
           05  FILLER           PIC X.
           05  K-LIMIT          PIC 9(5)V99.
           05  FILLER           PIC X.
           05  K-STAND          PIC 9(5)V99.
           05  FILLER           PIC X.
           05  K-ABLAUF         PIC 9(8).
           05  FILLER           PIC X(51).

       FD  TRANS-DATEI RECORDING MODE F.
       01  TRANS-SATZ.
           05  T-ID             PIC X(4).
           05  FILLER           PIC X.
           05  T-KARTE          PIC X(4).
           05  FILLER           PIC X.
           05  T-BETRAG         PIC 9(5)V99.
           05  FILLER           PIC X.
           05  T-DATUM          PIC 9(8).
           05  FILLER           PIC X(54).

       FD  ABLEHN-DATEI RECORDING MODE F.
       01  ABLEHN-SATZ          PIC X(80).

       WORKING-STORAGE SECTION.
       01  WS-ENDE-KONTEN       PIC X         VALUE 'N'.
       01  WS-ENDE-TRANS        PIC X         VALUE 'N'.
      * Tabelle: alle Konten im Speicher (hoechstens 20)
       01  WS-TABELLE.
           05  WS-KONTO         OCCURS 20 TIMES.
               10  WS-T-KARTE   PIC X(4).
               10  WS-T-LIMIT   PIC 9(5)V99.
               10  WS-T-STAND   PIC 9(5)V99.
               10  WS-T-ABLAUF  PIC 9(8).
       01  WS-ANZAHL-KONTEN     PIC 99        VALUE ZERO.
       01  WS-I                 PIC 99        VALUE ZERO.
       01  WS-TREFFER           PIC 99        VALUE ZERO.
       01  WS-NEUER-STAND       PIC 9(6)V99   VALUE ZERO.
      * Zwei Felder, damit kein Grund verloren geht
       01  WS-CODE-1            PIC 999       VALUE ZERO.
       01  WS-CODE-2            PIC 999       VALUE ZERO.

       01  WS-EINGANG-ANZ       PIC 9(3)      VALUE ZERO.
       01  WS-EINGANG-SUM       PIC 9(7)V99   VALUE ZERO.
       01  WS-OK-ANZ            PIC 9(3)      VALUE ZERO.
       01  WS-OK-SUM            PIC 9(7)V99   VALUE ZERO.
       01  WS-ABL-ANZ           PIC 9(3)      VALUE ZERO.
       01  WS-ABL-SUM           PIC 9(7)V99   VALUE ZERO.
       01  WS-BETRAG-AUS        PIC Z.ZZZ.ZZ9,99.

       01  WS-ABLEHN-ZEILE.
           05  A-ID             PIC X(4).
           05  FILLER           PIC X(2)      VALUE SPACES.
           05  A-KARTE          PIC X(4).
           05  A-BETRAG         PIC Z.ZZZ.ZZ9,99.
           05  FILLER           PIC X(10)     VALUE '   GRUND: '.
           05  A-CODE-1         PIC ZZZ.
           05  FILLER           PIC X         VALUE SPACE.
           05  A-CODE-2         PIC ZZZ.

       PROCEDURE DIVISION.
       HAUPTPROGRAMM.
           OPEN INPUT  KONTEN-DATEI TRANS-DATEI
           OPEN OUTPUT ABLEHN-DATEI
           PERFORM KONTO-LESEN
           PERFORM UNTIL WS-ENDE-KONTEN = 'J'
               PERFORM KONTO-MERKEN
               PERFORM KONTO-LESEN
           END-PERFORM
           PERFORM TRANS-LESEN
           PERFORM UNTIL WS-ENDE-TRANS = 'J'
               PERFORM TRANS-PRUEFEN
               IF WS-CODE-1 = ZERO AND WS-CODE-2 = ZERO
                   PERFORM TRANS-ANNEHMEN
               ELSE
                   PERFORM TRANS-ABLEHNEN
               END-IF
               PERFORM TRANS-LESEN
           END-PERFORM
           CLOSE KONTEN-DATEI TRANS-DATEI ABLEHN-DATEI
           PERFORM ABGLEICH
           GOBACK.

       KONTO-LESEN.
           READ KONTEN-DATEI
               AT END MOVE 'J' TO WS-ENDE-KONTEN
           END-READ.

       KONTO-MERKEN.
           ADD 1 TO WS-ANZAHL-KONTEN
           MOVE K-KARTE  TO WS-T-KARTE  (WS-ANZAHL-KONTEN)
           MOVE K-LIMIT  TO WS-T-LIMIT  (WS-ANZAHL-KONTEN)
           MOVE K-STAND  TO WS-T-STAND  (WS-ANZAHL-KONTEN)
           MOVE K-ABLAUF TO WS-T-ABLAUF (WS-ANZAHL-KONTEN).

       TRANS-LESEN.
           READ TRANS-DATEI
               AT END MOVE 'J' TO WS-ENDE-TRANS
               NOT AT END
                   ADD 1        TO WS-EINGANG-ANZ
                   ADD T-BETRAG TO WS-EINGANG-SUM
           END-READ.

       TRANS-PRUEFEN.
           MOVE ZERO TO WS-CODE-1 WS-CODE-2 WS-TREFFER
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-ANZAHL-KONTEN
               IF WS-T-KARTE (WS-I) = T-KARTE
                   MOVE WS-I TO WS-TREFFER
               END-IF
           END-PERFORM
           IF WS-TREFFER = ZERO
      * 100: Karte ist nicht bekannt
               MOVE 100 TO WS-CODE-1
           ELSE
               COMPUTE WS-NEUER-STAND =
                       WS-T-STAND (WS-TREFFER) + T-BETRAG
      * 102: Limit ueberschritten (genau am Limit ist erlaubt)
               IF WS-NEUER-STAND > WS-T-LIMIT (WS-TREFFER)
                   MOVE 102 TO WS-CODE-1
               END-IF
      * 103: Karte ist abgelaufen
               IF T-DATUM > WS-T-ABLAUF (WS-TREFFER)
                   MOVE 103 TO WS-CODE-2
               END-IF
           END-IF.

       TRANS-ANNEHMEN.
           ADD 1        TO WS-OK-ANZ
           ADD T-BETRAG TO WS-OK-SUM
      * Neuer Stand gilt schon fuer die naechste Transaktion
           MOVE WS-NEUER-STAND TO WS-T-STAND (WS-TREFFER)
           DISPLAY T-ID ' ANGENOMMEN'.

       TRANS-ABLEHNEN.
           ADD 1        TO WS-ABL-ANZ
           ADD T-BETRAG TO WS-ABL-SUM
           MOVE T-ID      TO A-ID
           MOVE T-KARTE   TO A-KARTE
           MOVE T-BETRAG  TO A-BETRAG
           MOVE WS-CODE-1 TO A-CODE-1
           MOVE WS-CODE-2 TO A-CODE-2
           WRITE ABLEHN-SATZ FROM WS-ABLEHN-ZEILE
           DISPLAY T-ID ' ABGELEHNT'.

       ABGLEICH.
           MOVE WS-EINGANG-SUM TO WS-BETRAG-AUS
           DISPLAY 'EINGANG    ' WS-EINGANG-ANZ WS-BETRAG-AUS
           MOVE WS-OK-SUM TO WS-BETRAG-AUS
           DISPLAY 'ANGENOMMEN ' WS-OK-ANZ WS-BETRAG-AUS
           MOVE WS-ABL-SUM TO WS-BETRAG-AUS
           DISPLAY 'ABGELEHNT  ' WS-ABL-ANZ WS-BETRAG-AUS
           IF WS-OK-SUM + WS-ABL-SUM = WS-EINGANG-SUM
              AND WS-OK-ANZ + WS-ABL-ANZ = WS-EINGANG-ANZ
               DISPLAY 'ABGLEICH OK'
           ELSE
               DISPLAY 'ABGLEICH FEHLER'
               MOVE 8 TO RETURN-CODE
           END-IF
      * RC 4: Lauf war in Ordnung, aber es gibt etwas zu pruefen
           IF WS-ABL-ANZ > ZERO AND RETURN-CODE = ZERO
               MOVE 4 TO RETURN-CODE
           END-IF.
