       >>SOURCE FORMAT FREE
      *> SPDX-License-Identifier: GPL-3.0-or-later
      *>
      *> The dialog that lists the programs of the user, from /proc, for a
      *> block that ends when a program exits.

      *> Connect the page of programs, once for each window.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-chooser-setup IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       COPY "tags.cpy".
       LOCAL-STORAGE SECTION.
       01  ls-label            USAGE POINTER.
       PROCEDURE DIVISION.
           CALL "gtk_label_new" USING BY CONTENT Z"No matching programs"
               RETURNING ls-label
           CALL "gtk_widget_add_css_class" USING BY VALUE ls-label
               BY CONTENT Z"dim-label"
           CALL "gtk_widget_set_margin_top" USING BY VALUE ls-label
               BY VALUE 12
           CALL "gtk_widget_set_margin_bottom" USING BY VALUE ls-label
               BY VALUE 12
           CALL "gtk_list_box_set_placeholder" USING BY VALUE lp-chooser-list
               BY VALUE ls-label
           CALL "lp_connect" USING BY VALUE lp-chooser-search
               BY CONTENT Z"search-changed"
               BY VALUE shape-one BY VALUE tag-search
           CALL "lp_connect" USING BY VALUE lp-chooser-list
               BY CONTENT Z"row-activated"
               BY VALUE shape-two BY VALUE tag-chosen
           CALL "lp_connect" USING BY VALUE lp-chooser
               BY CONTENT Z"hidden"
               BY VALUE shape-one BY VALUE tag-chooser-gone
           GOBACK.
       END PROGRAM lp-chooser-setup.

      *> Show the page of programs, as GNOME Settings shows a subpage.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-chooser-open IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       LOCAL-STORAGE SECTION.
       01  ls-visible          USAGE POINTER.
       PROCEDURE DIVISION.
           CALL "lp-window-open"
           CALL "adw_navigation_view_get_visible_page" USING
               BY VALUE lp-pages RETURNING ls-visible
           IF ls-visible = lp-chooser
               GOBACK
           END-IF
           CALL "gtk_editable_set_text" USING BY VALUE lp-chooser-search
               BY CONTENT X"00"
           CALL "lp-chooser-fill"
           CALL "adw_navigation_view_push_by_tag" USING BY VALUE lp-pages
               BY CONTENT Z"programs"
           CALL "gtk_widget_grab_focus" USING BY VALUE lp-chooser-search
           GOBACK.
       END PROGRAM lp-chooser-open.

      *> The page of programs closed, or its window was destroyed. A
      *> block that waited for a program does not start.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-chooser-gone IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       PROCEDURE DIVISION.
           IF lp-pending-start = 1
               MOVE 0 TO lp-pending-start
               CALL "lp-block-publish"
           END-IF
           GOBACK.
       END PROGRAM lp-chooser-gone.

      *> List the processes of this user that match the search, sorted by
      *> name. Kernel threads have no command line and do not show.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-chooser-fill IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       01  ws-table.
           05  ws-count        BINARY-LONG.
           05  ws-entry OCCURS 0 TO 2000 TIMES DEPENDING ON ws-count.
               10  ws-key      PIC X(64).
               10  ws-name     PIC X(64).
               10  ws-command  PIC X(160).
               10  ws-pid      BINARY-LONG.
       LOCAL-STORAGE SECTION.
       01  ls-dir              USAGE POINTER.
       01  ls-entry            USAGE POINTER.
       01  ls-row              USAGE POINTER.
       01  ls-pointer          USAGE POINTER.
       01  ls-pid-pointer.
           05  ls-pid-as-pointer USAGE POINTER.
       01  ls-pid-wide REDEFINES ls-pid-pointer BINARY-DOUBLE.
       01  ls-text             PIC X(256).
       01  ls-length           BINARY-LONG.
       01  ls-uid              BINARY-LONG.
       01  ls-self             BINARY-LONG.
       01  ls-owner            BINARY-LONG.
       01  ls-pid              BINARY-LONG.
       01  ls-found            BINARY-LONG.
       01  ls-search           PIC X(64).
       01  ls-search-length    BINARY-LONG.
       01  ls-hits             BINARY-LONG.
       01  ls-index            BINARY-LONG.
       01  ls-name             PIC X(64).
       01  ls-command          PIC X(160).
       01  ls-zero             PIC X(257).
       01  ls-folded           PIC X(224).
       PROCEDURE DIVISION.
           IF lp-chooser-list = NULL
               GOBACK
           END-IF
           CALL "gtk_editable_get_text" USING BY VALUE lp-chooser-search
               RETURNING ls-pointer
           CALL "lp-cstring" USING ls-pointer ls-text ls-search-length
           MOVE FUNCTION LOWER-CASE(ls-text) TO ls-search
           IF ls-search-length > 64
               MOVE 64 TO ls-search-length
           END-IF

           CALL "getuid" RETURNING ls-uid
           CALL "getpid" RETURNING ls-self
           MOVE 0 TO ws-count
           CALL "g_dir_open" USING BY CONTENT Z"/proc" BY VALUE 0
               BY REFERENCE OMITTED RETURNING ls-dir
           IF ls-dir = NULL
               GOBACK
           END-IF
           PERFORM UNTIL ws-count >= 2000
               CALL "g_dir_read_name" USING BY VALUE ls-dir
                   RETURNING ls-entry
               IF ls-entry = NULL
                   EXIT PERFORM
               END-IF
               CALL "lp-cstring" USING ls-entry ls-text ls-length
               IF ls-length > 0 AND ls-length < 10
                       AND ls-text(1:ls-length) IS NUMERIC
                   COMPUTE ls-pid = FUNCTION NUMVAL(ls-text(1:ls-length))
                   PERFORM read-process
               END-IF
           END-PERFORM
           CALL "g_dir_close" USING BY VALUE ls-dir
           IF ws-count > 1
               SORT ws-entry ON ASCENDING KEY ws-key ws-pid
           END-IF

           CALL "gtk_list_box_remove_all" USING BY VALUE lp-chooser-list
           PERFORM VARYING ls-index FROM 1 BY 1 UNTIL ls-index > ws-count
               MOVE 1 TO ls-hits
               IF ls-search-length > 0
                   MOVE 0 TO ls-hits
                   STRING ws-key(ls-index) " " ws-command(ls-index)
                       DELIMITED BY SIZE INTO ls-folded
                   MOVE FUNCTION LOWER-CASE(ls-folded) TO ls-folded
                   INSPECT ls-folded TALLYING ls-hits
                       FOR ALL ls-search(1:ls-search-length)
               END-IF
               IF ls-hits > 0
                   PERFORM add-row
               END-IF
           END-PERFORM
           GOBACK.

       read-process.
           IF ls-pid = ls-self
               EXIT PARAGRAPH
           END-IF
           CALL "lp-process-owner" USING ls-pid ls-owner
           IF ls-owner NOT = ls-uid
               EXIT PARAGRAPH
           END-IF
           CALL "lp-program-command" USING ls-pid ls-command ls-found
           IF ls-found = 0
               EXIT PARAGRAPH
           END-IF
           CALL "lp-program-name" USING ls-pid ls-name ls-found
           IF ls-found = 0 OR ls-name(1:1) = "("
               EXIT PARAGRAPH
           END-IF
           PERFORM full-name
           ADD 1 TO ws-count
           MOVE FUNCTION LOWER-CASE(ls-name) TO ws-key(ws-count)
           MOVE ls-name TO ws-name(ws-count)
           MOVE ls-command TO ws-command(ws-count)
           MOVE ls-pid TO ws-pid(ws-count).

      *> The kernel cuts a name at 15 bytes. The file name of the program,
      *> from the command line, is the full name when it starts the same.
       full-name.
           MOVE SPACES TO ls-text
           UNSTRING ls-command DELIMITED BY SPACE INTO ls-text
           MOVE 0 TO ls-length
           INSPECT FUNCTION REVERSE(ls-text) TALLYING ls-length
               FOR LEADING SPACES
           COMPUTE ls-length = 256 - ls-length
           PERFORM VARYING ls-index FROM ls-length BY -1
                   UNTIL ls-index < 1 OR ls-text(ls-index:1) = "/"
               CONTINUE
           END-PERFORM
           ADD 1 TO ls-index
           IF ls-index <= ls-length
               MOVE ls-text(ls-index:) TO ls-folded
               COMPUTE ls-hits = FUNCTION LENGTH(FUNCTION TRIM(ls-name))
               IF ls-folded(1:ls-hits) = ls-name(1:ls-hits)
                       AND FUNCTION LENGTH(FUNCTION TRIM(ls-folded)) <= 64
                   MOVE ls-folded TO ls-name
               END-IF
           END-IF.

       add-row.
           CALL "adw_action_row_new" RETURNING ls-row
           CALL "adw_preferences_row_set_use_markup" USING BY VALUE ls-row
               BY VALUE 0
           MOVE ws-name(ls-index) TO ls-text
           CALL "lp-zstring" USING ls-text ls-zero
           CALL "adw_preferences_row_set_title" USING BY VALUE ls-row
               BY REFERENCE ls-zero
           MOVE ws-command(ls-index) TO ls-text
           CALL "lp-zstring" USING ls-text ls-zero
           CALL "adw_action_row_set_subtitle" USING BY VALUE ls-row
               BY REFERENCE ls-zero
           CALL "adw_action_row_set_subtitle_lines" USING BY VALUE ls-row
               BY VALUE 1
           CALL "gtk_list_box_row_set_activatable" USING BY VALUE ls-row
               BY VALUE 1
           MOVE ws-pid(ls-index) TO ls-pid-wide
           CALL "g_object_set_data" USING BY VALUE ls-row
               BY CONTENT Z"pid" BY VALUE ls-pid-as-pointer
           CALL "gtk_list_box_append" USING BY VALUE lp-chooser-list
               BY VALUE ls-row.
       END PROGRAM lp-chooser-fill.

      *> A row was chosen. Its process becomes the one to watch.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-chooser-chosen IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       LOCAL-STORAGE SECTION.
       01  ls-pid-pointer.
           05  ls-pid-as-pointer USAGE POINTER.
       01  ls-pid-wide REDEFINES ls-pid-pointer BINARY-DOUBLE.
       01  ls-pid              BINARY-LONG.
       01  ls-name             PIC X(64).
       01  ls-found            BINARY-LONG.
       01  ls-start            BINARY-LONG.
       LINKAGE SECTION.
       01  l-row               USAGE POINTER.
       PROCEDURE DIVISION USING l-row.
           CALL "g_object_get_data" USING BY VALUE l-row BY CONTENT Z"pid"
               RETURNING ls-pid-as-pointer
           MOVE ls-pid-wide TO ls-pid
           CALL "lp-program-name" USING ls-pid ls-name ls-found
           IF ls-found = 0
      *>       The program exited while the list was open.
               CALL "lp-chooser-fill"
               GOBACK
           END-IF
           MOVE lp-pending-start TO ls-start
           MOVE 0 TO lp-pending-start
           MOVE ls-pid TO lp-pid
           MOVE ls-name TO lp-pid-name
           CALL "adw_navigation_view_pop" USING BY VALUE lp-pages
           IF lp-awake = 1
               CALL "lp-block-ending"
               CALL "lp-block-publish"
           END-IF
           IF ls-start = 1
               CALL "lp-block-start"
           END-IF
           CALL "lp-window-sync"
           GOBACK.
       END PROGRAM lp-chooser-chosen.

      *> The short name of a process, from /proc/PID/comm.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-program-name IS RECURSIVE.
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01  ls-path             PIC X(64).
       01  ls-number           PIC Z(9)9.
       01  ls-contents         USAGE POINTER.
       01  ls-size             BINARY-DOUBLE.
       01  ls-ok               BINARY-LONG.
       01  ls-text             PIC X(256).
       01  ls-length           BINARY-LONG.
       LINKAGE SECTION.
       01  l-pid               BINARY-LONG.
       01  l-name              PIC X(64).
       01  l-found             BINARY-LONG.
       PROCEDURE DIVISION USING l-pid l-name l-found.
           MOVE 0 TO l-found
           MOVE SPACES TO l-name
           MOVE l-pid TO ls-number
           MOVE SPACES TO ls-path
           STRING "/proc/" FUNCTION TRIM(ls-number) "/comm" X"00"
               DELIMITED BY SIZE INTO ls-path
           SET ls-contents TO NULL
           CALL "g_file_get_contents" USING BY REFERENCE ls-path
               BY REFERENCE ls-contents BY REFERENCE ls-size
               BY REFERENCE OMITTED RETURNING ls-ok
           IF ls-ok = 0
               GOBACK
           END-IF
           CALL "lp-cstring" USING ls-contents ls-text ls-length
           CALL "g_free" USING BY VALUE ls-contents
           INSPECT ls-text REPLACING ALL X"0A" BY SPACE
           IF ls-text = SPACES
               GOBACK
           END-IF
           MOVE ls-text TO l-name
           MOVE 1 TO l-found
           GOBACK.
       END PROGRAM lp-program-name.

      *> The command line of a process, from /proc/PID/cmdline, where a
      *> zero byte separates the arguments.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-program-command IS RECURSIVE.
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01  ls-path             PIC X(64).
       01  ls-number           PIC Z(9)9.
       01  ls-contents         USAGE POINTER.
       01  ls-size             BINARY-DOUBLE.
       01  ls-length           BINARY-LONG.
       01  ls-ok               BINARY-LONG.
       LINKAGE SECTION.
       01  l-pid               BINARY-LONG.
       01  l-command           PIC X(160).
       01  l-found             BINARY-LONG.
       01  l-raw               PIC X(160).
       PROCEDURE DIVISION USING l-pid l-command l-found.
           MOVE 0 TO l-found
           MOVE SPACES TO l-command
           MOVE l-pid TO ls-number
           MOVE SPACES TO ls-path
           STRING "/proc/" FUNCTION TRIM(ls-number) "/cmdline" X"00"
               DELIMITED BY SIZE INTO ls-path
           SET ls-contents TO NULL
           CALL "g_file_get_contents" USING BY REFERENCE ls-path
               BY REFERENCE ls-contents BY REFERENCE ls-size
               BY REFERENCE OMITTED RETURNING ls-ok
           IF ls-ok = 0
               GOBACK
           END-IF
           IF ls-size > 0
               MOVE ls-size TO ls-length
               IF ls-length > 160
                   MOVE 160 TO ls-length
               END-IF
               SET ADDRESS OF l-raw TO ls-contents
               MOVE l-raw(1:ls-length) TO l-command
               INSPECT l-command REPLACING ALL X"00" BY SPACE
                   ALL X"0A" BY SPACE ALL X"09" BY SPACE
               IF l-command NOT = SPACES
                   MOVE 1 TO l-found
               END-IF
           END-IF
           CALL "g_free" USING BY VALUE ls-contents
           GOBACK.
       END PROGRAM lp-program-command.

      *> The user ID that owns a process, or -1.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-process-owner IS RECURSIVE.
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01  ls-path             PIC X(64).
       01  ls-number           PIC Z(9)9.
       01  ls-file             USAGE POINTER.
       01  ls-info             USAGE POINTER.
       LINKAGE SECTION.
       01  l-pid               BINARY-LONG.
       01  l-owner             BINARY-LONG.
       PROCEDURE DIVISION USING l-pid l-owner.
           MOVE -1 TO l-owner
           MOVE l-pid TO ls-number
           MOVE SPACES TO ls-path
           STRING "/proc/" FUNCTION TRIM(ls-number) X"00"
               DELIMITED BY SIZE INTO ls-path
           CALL "g_file_new_for_path" USING BY REFERENCE ls-path
               RETURNING ls-file
           CALL "g_file_query_info" USING BY VALUE ls-file
               BY CONTENT Z"unix::uid" BY VALUE 0 BY REFERENCE OMITTED
               BY REFERENCE OMITTED RETURNING ls-info
           IF ls-info NOT = NULL
               CALL "g_file_info_get_attribute_uint32" USING
                   BY VALUE ls-info BY CONTENT Z"unix::uid"
                   RETURNING l-owner
               CALL "g_object_unref" USING BY VALUE ls-info
           END-IF
           CALL "g_object_unref" USING BY VALUE ls-file
           GOBACK.
       END PROGRAM lp-process-owner.
