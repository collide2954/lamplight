       >>SOURCE FORMAT FREE
      *> SPDX-License-Identifier: GPL-3.0-or-later
      *>
      *> Text between COBOL and C. A C string ends with a zero byte, and a
      *> COBOL field has a fixed length and ends in spaces.

      *> Copy the C string at l-pointer into l-text, and set l-length to
      *> its length in bytes. A NULL pointer gives spaces and 0.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-cstring IS RECURSIVE.
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01  ls-full             BINARY-LONG.
       LINKAGE SECTION.
       01  l-pointer           USAGE POINTER.
       01  l-text              PIC X(256).
       01  l-length            BINARY-LONG.
       PROCEDURE DIVISION USING l-pointer l-text l-length.
           MOVE SPACES TO l-text
           MOVE 0 TO l-length
           IF l-pointer = NULL
               GOBACK
           END-IF
      *>   g_strlcpy writes at most 255 bytes and a zero byte, and returns
      *>   the length of the whole source.
           CALL "g_strlcpy" USING BY REFERENCE l-text BY VALUE l-pointer
               BY VALUE 256 RETURNING ls-full
           MOVE ls-full TO l-length
           IF l-length > 255
               MOVE 255 TO l-length
           END-IF
           MOVE SPACE TO l-text(l-length + 1:1)
           GOBACK.
       END PROGRAM lp-cstring.

      *> Copy l-text without its trailing spaces into l-zero, followed by a
      *> zero byte, for a C function.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-zstring IS RECURSIVE.
       DATA DIVISION.
       LINKAGE SECTION.
       01  l-text              PIC X(256).
       01  l-zero              PIC X(257).
       PROCEDURE DIVISION USING l-text l-zero.
           MOVE SPACES TO l-zero
           IF l-text = SPACES
               MOVE X"00" TO l-zero(1:1)
           ELSE
               STRING FUNCTION TRIM(l-text TRAILING) X"00"
                   DELIMITED BY SIZE INTO l-zero
           END-IF
           GOBACK.
       END PROGRAM lp-zstring.
