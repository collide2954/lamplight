       >>SOURCE FORMAT FREE
      *> SPDX-License-Identifier: GPL-3.0-or-later
      *>
      *> Lamplight keeps a GNOME desktop awake. This program creates the
      *> application and runs the main loop of GLib. Every callback of
      *> GLib reaches lp_event in event.cob through shim.c.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lamplight.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       COPY "tags.cpy".
       01  ws-arg-count        BINARY-LONG.
       01  ws-argc             BINARY-LONG.
       01  ws-index            BINARY-LONG.
       01  ws-slot             BINARY-LONG.
       01  ws-word             PIC X(255).
       01  ws-args.
           05  ws-arg          PIC X(256) OCCURS 16 TIMES.
       01  ws-argv.
           05  ws-argv-ptr     USAGE POINTER OCCURS 17 TIMES.
       01  ws-test-minute      PIC X(8).
       01  ws-status           BINARY-LONG.

       PROCEDURE DIVISION.
           INITIALIZE lp-state
           MOVE -1 TO lp-lid-fd
           MOVE -1 TO lp-pid-fd
           MOVE 60 TO lp-minute
           MOVE "Off" TO lp-status
           ACCEPT ws-test-minute FROM ENVIRONMENT "LAMPLIGHT_TEST_MINUTE"
           IF ws-test-minute NOT = SPACES
               MOVE 1 TO lp-minute
           END-IF

      *>   GApplication reads its options from argv. GnuCOBOL gives the
      *>   arguments one at a time and leaves out the name of the program.
           MOVE SPACES TO ws-args
           STRING "lamplight" X"00" DELIMITED BY SIZE INTO ws-arg(1)
           ACCEPT ws-arg-count FROM ARGUMENT-NUMBER
           IF ws-arg-count > 15
               MOVE 15 TO ws-arg-count
           END-IF
           PERFORM VARYING ws-index FROM 1 BY 1 UNTIL ws-index > ws-arg-count
               COMPUTE ws-slot = ws-index + 1
               MOVE SPACES TO ws-word
               ACCEPT ws-word FROM ARGUMENT-VALUE
               STRING FUNCTION TRIM(ws-word TRAILING) X"00"
                   DELIMITED BY SIZE INTO ws-arg(ws-slot)
           END-PERFORM
           COMPUTE ws-argc = ws-arg-count + 1
           PERFORM VARYING ws-index FROM 1 BY 1 UNTIL ws-index > ws-argc
               SET ws-argv-ptr(ws-index) TO ADDRESS OF ws-arg(ws-index)
           END-PERFORM
           COMPUTE ws-slot = ws-argc + 1
           SET ws-argv-ptr(ws-slot) TO NULL

           CALL "adw_application_new" USING
               BY CONTENT Z"io.github.collide2954.Lamplight"
               BY VALUE 0
               RETURNING lp-app
           CALL "lp_connect" USING BY VALUE lp-app BY CONTENT Z"startup"
               BY VALUE shape-one BY VALUE tag-startup
           CALL "lp_connect" USING BY VALUE lp-app BY CONTENT Z"activate"
               BY VALUE shape-one BY VALUE tag-activate
           CALL "lp_connect" USING BY VALUE lp-app
               BY CONTENT Z"handle-local-options"
               BY VALUE shape-two-answer BY VALUE tag-local-options

      *>   The arguments: 0 is G_OPTION_ARG_NONE, 1 STRING, 2 INT.
           CALL "g_application_add_main_option" USING BY VALUE lp-app
               BY CONTENT Z"for" BY VALUE 0 BY VALUE 0 BY VALUE 2
               BY CONTENT Z"Keep the computer awake for MINUTES"
               BY CONTENT Z"MINUTES"
           CALL "g_application_add_main_option" USING BY VALUE lp-app
               BY CONTENT Z"until" BY VALUE 0 BY VALUE 0 BY VALUE 1
               BY CONTENT Z"Keep the computer awake until HH:MM"
               BY CONTENT Z"HH:MM"
           CALL "g_application_add_main_option" USING BY VALUE lp-app
               BY CONTENT Z"while-running" BY VALUE 0 BY VALUE 0 BY VALUE 2
               BY CONTENT Z"Keep the computer awake until the process PID exits"
               BY CONTENT Z"PID"
           CALL "g_application_add_main_option" USING BY VALUE lp-app
               BY CONTENT Z"off" BY VALUE 0 BY VALUE 0 BY VALUE 0
               BY CONTENT Z"End the block"
               BY REFERENCE OMITTED

           CALL "g_application_run" USING BY VALUE lp-app
               BY VALUE ws-argc BY REFERENCE ws-argv
               RETURNING ws-status
           CALL "g_object_unref" USING BY VALUE lp-app
           MOVE ws-status TO RETURN-CODE
           STOP RUN.
       END PROGRAM lamplight.
