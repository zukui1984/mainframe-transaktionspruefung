//TRANFEHL JOB 1,NOTIFY=&SYSUID
//*-------------------------------------------------------------
//* Testlauf mit Ablehnungen, erwartet CC 0004
//* Schritt 1: COBOL-Programm uebersetzen und binden
//*-------------------------------------------------------------
//COBRUN   EXEC IGYWCL
//COBOL.SYSIN  DD DSN=&SYSUID..CBL(TRANPRF),DISP=SHR
//LKED.SYSLMOD DD DSN=&SYSUID..LOAD(TRANPRF),DISP=SHR
//*-------------------------------------------------------------
//* Schritt 2: Transaktionen pruefen
//* KONTEN: Karte, Limit, Stand, Ablaufdatum
//* TRANS:  ID, Karte, Betrag, Datum
//*-------------------------------------------------------------
//         IF RC <= 4 THEN
//RUN      EXEC PGM=TRANPRF
//STEPLIB  DD DSN=&SYSUID..LOAD,DISP=SHR
//KONTEN   DD *
K001 0100000 0020000 20271231
K002 0050000 0045000 20271231
K003 0100000 0000000 20261130
K004 0030000 0029000 20261031
/*
//TRANS    DD *
T001 K001 0010000 20261201
T002 K009 0002500 20261201
T003 K002 0005000 20261201
T004 K002 0000001 20261201
T005 K003 0004000 20261201
T006 K004 0002000 20261201
/*
//ABLEHN   DD SYSOUT=*
//SYSOUT   DD SYSOUT=*
//         ENDIF
//*-------------------------------------------------------------
//* Schritt 3: laeuft nur, wenn es Ablehnungen gab (RC 4)
//*-------------------------------------------------------------
//         IF RUN.RC = 4 THEN
//MELDUNG  EXEC PGM=IEBGENER
//SYSPRINT DD SYSOUT=*
//SYSIN    DD DUMMY
//SYSUT1   DD *
ACHTUNG: ES GIBT ABGELEHNTE TRANSAKTIONEN.
1. AUSGABE ABLEHN PRUEFEN.
2. JOB NICHT EINFACH NEU STARTEN.
3. FACHBEREICH INFORMIEREN.
/*
//SYSUT2   DD SYSOUT=*
//         ENDIF
