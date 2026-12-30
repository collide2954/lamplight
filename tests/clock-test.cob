       >>SOURCE FORMAT FREE
      *> SPDX-License-Identifier: GPL-3.0-or-later
      *>
      *> Tests of clock.cob. The program prints each failed case and ends
      *> with return code 1 if any case failed.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. clock-test.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  ws-failures         BINARY-LONG VALUE 0.
       01  ws-cases            BINARY-LONG VALUE 0.
       01  ws-hour             BINARY-LONG.
       01  ws-minute           BINARY-LONG.
       01  ws-now-hour         BINARY-LONG.
       01  ws-now-minute       BINARY-LONG.
       01  ws-now-second       BINARY-LONG.
       01  ws-seconds          BINARY-LONG.
       01  ws-expected-seconds BINARY-LONG.
       01  ws-text             PIC X(80).
       01  ws-expected-text    PIC X(80).
       01  ws-clock            PIC X(5).
       01  ws-input            PIC X(256).
       01  ws-valid            BINARY-LONG.
       01  ws-expected-valid   BINARY-LONG.
       01  ws-shown            PIC -(9)9.

       PROCEDURE DIVISION.
      *>   The seconds until a clock time.
           MOVE 18 TO ws-hour
           MOVE 30 TO ws-minute
           MOVE 18 TO ws-now-hour
           MOVE 0 TO ws-now-minute
           MOVE 0 TO ws-now-second
           MOVE 1800 TO ws-expected-seconds
           PERFORM check-until
      *>   A time that has passed today is tomorrow.
           MOVE 17 TO ws-hour
           MOVE 0 TO ws-minute
           COMPUTE ws-expected-seconds = 86400 - 3600
           PERFORM check-until
      *>   The same minute now is a whole day away.
           MOVE 18 TO ws-hour
           MOVE 0 TO ws-minute
           MOVE 86400 TO ws-expected-seconds
           PERFORM check-until
      *>   Across midnight, with seconds.
           MOVE 0 TO ws-hour
           MOVE 5 TO ws-minute
           MOVE 23 TO ws-now-hour
           MOVE 59 TO ws-now-minute
           MOVE 30 TO ws-now-second
           MOVE 330 TO ws-expected-seconds
           PERFORM check-until

      *>   The time left, in words.
           MOVE 0 TO ws-seconds
           MOVE "Less than 1 min left" TO ws-expected-text
           PERFORM check-left
           MOVE 59 TO ws-seconds
           PERFORM check-left
           MOVE 60 TO ws-seconds
           MOVE "1 min left" TO ws-expected-text
           PERFORM check-left
           MOVE 61 TO ws-seconds
           MOVE "2 min left" TO ws-expected-text
           PERFORM check-left
           MOVE 3600 TO ws-seconds
           MOVE "1 h left" TO ws-expected-text
           PERFORM check-left
           MOVE 3601 TO ws-seconds
           MOVE "1 h 1 min left" TO ws-expected-text
           PERFORM check-left
           MOVE 7500 TO ws-seconds
           MOVE "2 h 5 min left" TO ws-expected-text
           PERFORM check-left
           MOVE 86400 TO ws-seconds
           MOVE "24 h left" TO ws-expected-text
           PERFORM check-left

      *>   A clock time as text.
           MOVE 8 TO ws-hour
           MOVE 5 TO ws-minute
           ADD 1 TO ws-cases
           CALL "lp-clock-text" USING ws-hour ws-minute ws-clock
           IF ws-clock NOT = "08:05"
               DISPLAY "lp-clock-text 8 5: got " ws-clock
               ADD 1 TO ws-failures
           END-IF

      *>   Reading a clock time.
           MOVE "18:30" TO ws-input
           MOVE 1 TO ws-expected-valid
           MOVE 18 TO ws-hour
           MOVE 30 TO ws-minute
           PERFORM check-parse
           MOVE "7:05" TO ws-input
           MOVE 7 TO ws-hour
           MOVE 5 TO ws-minute
           PERFORM check-parse
           MOVE 0 TO ws-expected-valid
           MOVE "24:00" TO ws-input
           PERFORM check-parse
           MOVE "12:60" TO ws-input
           PERFORM check-parse
           MOVE "12:5" TO ws-input
           PERFORM check-parse
           MOVE "1230" TO ws-input
           PERFORM check-parse
           MOVE "ab:cd" TO ws-input
           PERFORM check-parse
           MOVE "1:2:3" TO ws-input
           PERFORM check-parse

           MOVE ws-cases TO ws-shown
           DISPLAY FUNCTION TRIM(ws-shown) " cases"
           IF ws-failures > 0
               MOVE ws-failures TO ws-shown
               DISPLAY FUNCTION TRIM(ws-shown) " failed"
               MOVE 1 TO RETURN-CODE
           ELSE
               MOVE 0 TO RETURN-CODE
           END-IF
           STOP RUN.

       check-until.
           ADD 1 TO ws-cases
           CALL "lp-seconds-until" USING ws-hour ws-minute ws-now-hour
               ws-now-minute ws-now-second ws-seconds
           IF ws-seconds NOT = ws-expected-seconds
               MOVE ws-seconds TO ws-shown
               DISPLAY "lp-seconds-until " ws-hour ":" ws-minute " from "
                   ws-now-hour ":" ws-now-minute ":" ws-now-second
                   ": got " FUNCTION TRIM(ws-shown)
               ADD 1 TO ws-failures
           END-IF.

       check-left.
           ADD 1 TO ws-cases
           CALL "lp-left-text" USING ws-seconds ws-text
           IF ws-text NOT = ws-expected-text
               MOVE ws-seconds TO ws-shown
               DISPLAY "lp-left-text " FUNCTION TRIM(ws-shown) ": got '"
                   FUNCTION TRIM(ws-text) "', expected '"
                   FUNCTION TRIM(ws-expected-text) "'"
               ADD 1 TO ws-failures
           END-IF.

       check-parse.
           ADD 1 TO ws-cases
           MOVE -1 TO ws-now-hour
           MOVE -1 TO ws-now-minute
           CALL "lp-parse-clock" USING ws-input ws-now-hour ws-now-minute
               ws-valid
           IF ws-valid NOT = ws-expected-valid
                   OR (ws-valid = 1 AND (ws-now-hour NOT = ws-hour
                       OR ws-now-minute NOT = ws-minute))
               DISPLAY "lp-parse-clock '" FUNCTION TRIM(ws-input)
                   "': valid " ws-valid
               ADD 1 TO ws-failures
           END-IF.
       END PROGRAM clock-test.
