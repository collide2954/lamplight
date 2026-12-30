       >>SOURCE FORMAT FREE
      *> SPDX-License-Identifier: GPL-3.0-or-later
      *>
      *> lp_event receives every callback from shim.c: the number of the
      *> event and two pointers, whose meaning depends on the event. Its
      *> RETURN-CODE is the answer of a callback that answers. A change
      *> made here can emit a signal that calls lp_event again, so the
      *> program is RECURSIVE.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. "lp_event" IS RECURSIVE.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       COPY "tags.cpy".
       01  ws-by-hand          BINARY-LONG VALUE 0.
       LOCAL-STORAGE SECTION.
       01  ls-cast.
           05  ls-cast-ptr     USAGE POINTER.
       01  ls-cast-num REDEFINES ls-cast BINARY-DOUBLE.
       01  ls-value            BINARY-LONG.
       01  ls-fd               BINARY-LONG.
       01  ls-text             PIC X(256).
       01  ls-length           BINARY-LONG.
       LINKAGE SECTION.
       01  l-tag               BINARY-LONG.
       01  l-first             USAGE POINTER.
       01  l-second            USAGE POINTER.

       PROCEDURE DIVISION USING l-tag l-first l-second.
           MOVE 0 TO RETURN-CODE
           EVALUATE l-tag
               WHEN tag-startup
                   CALL "lp-startup"
               WHEN tag-activate
                   CALL "lp-window-open"
               WHEN tag-local-options
                   CALL "lp-local-options" USING l-second
               WHEN tag-awake-state
                   CALL "g_variant_get_boolean" USING BY VALUE l-second
                       RETURNING ls-value
                   IF ls-value = 0
                       CALL "lp-block-stop" USING ws-by-hand
                   ELSE
                       CALL "lp-block-start"
                   END-IF
               WHEN tag-start-for
                   CALL "g_variant_get_uint32" USING BY VALUE l-second
                       RETURNING ls-value
                   CALL "lp-start-for" USING ls-value
               WHEN tag-start-until
                   CALL "g_variant_get_string" USING BY VALUE l-second
                       BY REFERENCE OMITTED RETURNING ls-cast-ptr
                   CALL "lp-cstring" USING ls-cast-ptr ls-text ls-length
                   CALL "lp-start-until" USING ls-text
               WHEN tag-start-watching
                   CALL "g_variant_get_int32" USING BY VALUE l-second
                       RETURNING ls-value
                   CALL "lp-start-watching" USING ls-value
               WHEN tag-stop
                   CALL "lp-block-stop" USING ws-by-hand
               WHEN tag-show
                   CALL "lp-window-open"
               WHEN tag-quit
                   CALL "lp-block-stop" USING ws-by-hand
                   CALL "g_application_quit" USING BY VALUE lp-app
               WHEN tag-about
                   CALL "lp-about"
               WHEN tag-setting
                   CALL "lp-cstring" USING l-second ls-text ls-length
                   CALL "lp-settings-load"
                   CALL "lp-block-apply" USING ls-text
                   CALL "lp-window-sync"
               WHEN tag-tick
                   CALL "lp-tick"
               WHEN tag-program-exit
                   SET ls-cast-ptr TO l-first
                   MOVE ls-cast-num TO ls-fd
                   CALL "lp-program-exited" USING ls-fd
               WHEN tag-battery
                   CALL "lp-battery-changed"
               WHEN tag-window-gone
                   CALL "lp-window-gone"
               WHEN tag-spin-output
                   CALL "lp-spin-output" USING l-first
                   MOVE 1 TO RETURN-CODE
               WHEN tag-row-awake THRU tag-row-battery
                   IF lp-syncing = 0
                       CALL "lp-window-changed" USING l-tag l-first
                   END-IF
               WHEN tag-search
                   CALL "lp-chooser-fill"
               WHEN tag-chosen
                   CALL "lp-chooser-chosen" USING l-second
               WHEN tag-chooser-gone
                   CALL "lp-chooser-gone"
           END-EVALUATE
           GOBACK.
       END PROGRAM "lp_event".
