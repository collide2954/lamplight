       >>SOURCE FORMAT FREE
      *> SPDX-License-Identifier: GPL-3.0-or-later
      *>
      *> Clock arithmetic and the words for a time. These programs read
      *> and write only their arguments, so tests/clock-test.cob checks
      *> them without GLib.

      *> The seconds from the clock time now-hour:now-minute:now-second to
      *> the next hour:minute, from 1 to 86400. A time that has passed
      *> today means the same time tomorrow. On a night when the clocks
      *> change, the answer is one hour off.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-seconds-until IS RECURSIVE.
       DATA DIVISION.
       LINKAGE SECTION.
       01  l-hour              BINARY-LONG.
       01  l-minute            BINARY-LONG.
       01  l-now-hour          BINARY-LONG.
       01  l-now-minute        BINARY-LONG.
       01  l-now-second        BINARY-LONG.
       01  l-seconds           BINARY-LONG.
       PROCEDURE DIVISION USING l-hour l-minute l-now-hour l-now-minute
               l-now-second l-seconds.
           COMPUTE l-seconds = (l-hour * 3600 + l-minute * 60)
               - (l-now-hour * 3600 + l-now-minute * 60 + l-now-second)
           IF l-seconds <= 0
               ADD 86400 TO l-seconds
           END-IF
           GOBACK.
       END PROGRAM lp-seconds-until.

      *> The time left, in words: "2 h 5 min left", "45 min left",
      *> "1 h left" or "Less than 1 min left". Minutes round up, so the
      *> text never shows 0 min while time is left.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-left-text IS RECURSIVE.
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01  ls-minutes          BINARY-LONG.
       01  ls-hours            BINARY-LONG.
       01  ls-rest             BINARY-LONG.
       01  ls-number           PIC Z(4)9.
       01  ls-hours-text       PIC X(8).
       01  ls-rest-text        PIC X(8).
       LINKAGE SECTION.
       01  l-seconds           BINARY-LONG.
       01  l-text              PIC X(80).
       PROCEDURE DIVISION USING l-seconds l-text.
           MOVE SPACES TO l-text
           IF l-seconds < 60
               MOVE "Less than 1 min left" TO l-text
               GOBACK
           END-IF
           COMPUTE ls-minutes = (l-seconds + 59) / 60
           DIVIDE ls-minutes BY 60 GIVING ls-hours REMAINDER ls-rest
           MOVE ls-hours TO ls-number
           MOVE FUNCTION TRIM(ls-number) TO ls-hours-text
           MOVE ls-rest TO ls-number
           MOVE FUNCTION TRIM(ls-number) TO ls-rest-text
           EVALUATE TRUE
               WHEN ls-hours = 0
                   STRING FUNCTION TRIM(ls-rest-text) " min left"
                       DELIMITED BY SIZE INTO l-text
               WHEN ls-rest = 0
                   STRING FUNCTION TRIM(ls-hours-text) " h left"
                       DELIMITED BY SIZE INTO l-text
               WHEN OTHER
                   STRING FUNCTION TRIM(ls-hours-text) " h "
                       FUNCTION TRIM(ls-rest-text) " min left"
                       DELIMITED BY SIZE INTO l-text
           END-EVALUATE
           GOBACK.
       END PROGRAM lp-left-text.

      *> A clock time as HH:MM.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-clock-text IS RECURSIVE.
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01  ls-hh               PIC 99.
       01  ls-mm               PIC 99.
       LINKAGE SECTION.
       01  l-hour              BINARY-LONG.
       01  l-minute            BINARY-LONG.
       01  l-text              PIC X(5).
       PROCEDURE DIVISION USING l-hour l-minute l-text.
           MOVE l-hour TO ls-hh
           MOVE l-minute TO ls-mm
           STRING ls-hh ":" ls-mm DELIMITED BY SIZE INTO l-text
           GOBACK.
       END PROGRAM lp-clock-text.

      *> Read HH:MM or H:MM. l-valid is 1 for a valid time, else 0.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-parse-clock IS RECURSIVE.
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01  ls-hour-text        PIC X(8).
       01  ls-minute-text      PIC X(8).
       01  ls-colons           BINARY-LONG.
       LINKAGE SECTION.
       01  l-text              PIC X(256).
       01  l-hour              BINARY-LONG.
       01  l-minute            BINARY-LONG.
       01  l-valid             BINARY-LONG.
       PROCEDURE DIVISION USING l-text l-hour l-minute l-valid.
           MOVE 0 TO l-valid
           MOVE 0 TO ls-colons
           INSPECT l-text TALLYING ls-colons FOR ALL ":"
           IF ls-colons NOT = 1
               GOBACK
           END-IF
           UNSTRING FUNCTION TRIM(l-text) DELIMITED BY ":"
               INTO ls-hour-text ls-minute-text
           IF FUNCTION TRIM(ls-hour-text) IS NOT NUMERIC
                   OR FUNCTION TRIM(ls-minute-text) IS NOT NUMERIC
                   OR FUNCTION LENGTH(FUNCTION TRIM(ls-hour-text)) > 2
                   OR FUNCTION LENGTH(FUNCTION TRIM(ls-minute-text)) NOT = 2
               GOBACK
           END-IF
           COMPUTE l-hour = FUNCTION NUMVAL(ls-hour-text)
           COMPUTE l-minute = FUNCTION NUMVAL(ls-minute-text)
           IF l-hour <= 23 AND l-minute <= 59
               MOVE 1 TO l-valid
           END-IF
           GOBACK.
       END PROGRAM lp-parse-clock.
