       >>SOURCE FORMAT FREE
      *> SPDX-License-Identifier: GPL-3.0-or-later
      *>
      *> The application: its actions, its settings, its options on the
      *> command line and the About dialog.

      *> Create the settings and the actions, once for each process.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-startup IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       COPY "tags.cpy".
       01  ws-accels.
           05  ws-accel        USAGE POINTER OCCURS 2 TIMES.
       01  ws-quit-key         PIC X(16) VALUE Z"<Control>q".
       01  ws-close-key        PIC X(16) VALUE Z"<Control>w".
       LOCAL-STORAGE SECTION.
       01  ls-state            USAGE POINTER.
       01  ls-action           USAGE POINTER.
       01  ls-type             USAGE POINTER.
       01  ls-name             PIC X(32).
       01  ls-type-name        PIC X(4).
       01  ls-tag              BINARY-LONG.
       PROCEDURE DIVISION.
           CALL "g_settings_new" USING
               BY CONTENT Z"io.github.collide2954.Lamplight"
               RETURNING lp-settings
           CALL "lp_connect" USING BY VALUE lp-settings BY CONTENT Z"changed"
               BY VALUE shape-two BY VALUE tag-setting
           CALL "lp-settings-load"

      *>   app.awake holds the block as true or false. Its activation
      *>   with no parameter switches the state, and other programs can
      *>   set the state over D-Bus.
           CALL "g_variant_new_boolean" USING BY VALUE 0 RETURNING ls-state
           CALL "g_simple_action_new_stateful" USING BY CONTENT Z"awake"
               BY REFERENCE OMITTED BY VALUE ls-state RETURNING lp-act-awake
           CALL "lp_connect" USING BY VALUE lp-act-awake
               BY CONTENT Z"change-state" BY VALUE shape-two
               BY VALUE tag-awake-state
           CALL "g_action_map_add_action" USING BY VALUE lp-app
               BY VALUE lp-act-awake

      *>   app.status holds the line that the window and the toggle show.
      *>   It is turned off, so that other programs can read it but not
      *>   set it.
           CALL "g_variant_new_string" USING BY CONTENT Z"Off"
               RETURNING ls-state
           CALL "g_simple_action_new_stateful" USING BY CONTENT Z"status"
               BY REFERENCE OMITTED BY VALUE ls-state RETURNING lp-act-status
           CALL "g_simple_action_set_enabled" USING BY VALUE lp-act-status
               BY VALUE 0
           CALL "g_action_map_add_action" USING BY VALUE lp-app
               BY VALUE lp-act-status

           MOVE Z"start-for" TO ls-name
           MOVE Z"u" TO ls-type-name
           MOVE tag-start-for TO ls-tag
           PERFORM add-action
           MOVE Z"start-until" TO ls-name
           MOVE Z"s" TO ls-type-name
           MOVE tag-start-until TO ls-tag
           PERFORM add-action
           MOVE Z"start-watching" TO ls-name
           MOVE Z"i" TO ls-type-name
           MOVE tag-start-watching TO ls-tag
           PERFORM add-action
           MOVE SPACES TO ls-type-name
           MOVE Z"stop" TO ls-name
           MOVE tag-stop TO ls-tag
           PERFORM add-action
           MOVE Z"show" TO ls-name
           MOVE tag-show TO ls-tag
           PERFORM add-action
           MOVE Z"quit" TO ls-name
           MOVE tag-quit TO ls-tag
           PERFORM add-action
           MOVE Z"about" TO ls-name
           MOVE tag-about TO ls-tag
           PERFORM add-action

           SET ws-accel(1) TO ADDRESS OF ws-quit-key
           SET ws-accel(2) TO NULL
           CALL "gtk_application_set_accels_for_action" USING
               BY VALUE lp-app BY CONTENT Z"app.quit" BY REFERENCE ws-accels
           SET ws-accel(1) TO ADDRESS OF ws-close-key
           CALL "gtk_application_set_accels_for_action" USING
               BY VALUE lp-app BY CONTENT Z"window.close"
               BY REFERENCE ws-accels

      *>   Started by D-Bus with no block, the process ends after 10 s.
           CALL "g_application_set_inactivity_timeout" USING
               BY VALUE lp-app BY VALUE 10000
           GOBACK.

       add-action.
           IF ls-type-name = SPACES
               SET ls-type TO NULL
           ELSE
               CALL "g_variant_type_new" USING BY REFERENCE ls-type-name
                   RETURNING ls-type
           END-IF
           CALL "g_simple_action_new" USING BY REFERENCE ls-name
               BY VALUE ls-type RETURNING ls-action
           CALL "lp_connect" USING BY VALUE ls-action BY CONTENT Z"activate"
               BY VALUE shape-two BY VALUE ls-tag
           CALL "g_action_map_add_action" USING BY VALUE lp-app
               BY VALUE ls-action
           CALL "g_object_unref" USING BY VALUE ls-action
           IF ls-type NOT = NULL
               CALL "g_variant_type_free" USING BY VALUE ls-type
           END-IF.
       END PROGRAM lp-startup.

      *> Read every key of the settings into the state.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-settings-load IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       PROCEDURE DIVISION.
           CALL "g_settings_get_enum" USING BY VALUE lp-settings
               BY CONTENT Z"prevent" RETURNING lp-prevent
           CALL "g_settings_get_boolean" USING BY VALUE lp-settings
               BY CONTENT Z"lid-closed" RETURNING lp-lid
           CALL "g_settings_get_enum" USING BY VALUE lp-settings
               BY CONTENT Z"ending" RETURNING lp-ending
           CALL "g_settings_get_uint" USING BY VALUE lp-settings
               BY CONTENT Z"length" RETURNING lp-length
           CALL "g_settings_get_boolean" USING BY VALUE lp-settings
               BY CONTENT Z"length-custom" RETURNING lp-length-custom
           CALL "g_settings_get_int" USING BY VALUE lp-settings
               BY CONTENT Z"end-hour" RETURNING lp-end-hour
           CALL "g_settings_get_int" USING BY VALUE lp-settings
               BY CONTENT Z"end-minute" RETURNING lp-end-minute
           CALL "g_settings_get_boolean" USING BY VALUE lp-settings
               BY CONTENT Z"end-on-battery" RETURNING lp-end-battery
           GOBACK.
       END PROGRAM lp-settings-load.

      *> The options of the command line. An option sends one action to
      *> the running Lamplight over D-Bus, which starts it if needed, and
      *> this process ends. RETURN-CODE -1 lets GApplication go on.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-local-options IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       LOCAL-STORAGE SECTION.
       01  ls-value            USAGE POINTER.
       01  ls-parameter        USAGE POINTER.
       01  ls-text-pointer     USAGE POINTER.
       01  ls-number           BINARY-LONG.
       01  ls-text             PIC X(256).
       01  ls-zero             PIC X(257).
       01  ls-length           BINARY-LONG.
       01  ls-hour             BINARY-LONG.
       01  ls-minute           BINARY-LONG.
       01  ls-valid            BINARY-LONG.
       01  ls-action           PIC X(32).
       01  ls-answer           BINARY-LONG.
       LINKAGE SECTION.
       01  l-options           USAGE POINTER.
       PROCEDURE DIVISION USING l-options.
           SET ls-parameter TO NULL
           MOVE SPACES TO ls-action

           CALL "g_variant_dict_lookup_value" USING BY VALUE l-options
               BY CONTENT Z"for" BY REFERENCE OMITTED RETURNING ls-value
           IF ls-value NOT = NULL
               CALL "g_variant_get_int32" USING BY VALUE ls-value
                   RETURNING ls-number
               CALL "g_variant_unref" USING BY VALUE ls-value
               IF ls-number < 1 OR ls-number > 1440
                   DISPLAY "lamplight: --for takes 1 to 1440 minutes"
                       UPON SYSERR
                   MOVE 1 TO RETURN-CODE
                   GOBACK
               END-IF
               CALL "g_variant_new_uint32" USING BY VALUE ls-number
                   RETURNING ls-parameter
               MOVE Z"start-for" TO ls-action
           END-IF

           CALL "g_variant_dict_lookup_value" USING BY VALUE l-options
               BY CONTENT Z"until" BY REFERENCE OMITTED RETURNING ls-value
           IF ls-value NOT = NULL
               CALL "g_variant_get_string" USING BY VALUE ls-value
                   BY REFERENCE OMITTED RETURNING ls-text-pointer
               CALL "lp-cstring" USING ls-text-pointer ls-text ls-length
               CALL "g_variant_unref" USING BY VALUE ls-value
               CALL "lp-parse-clock" USING ls-text ls-hour ls-minute ls-valid
               IF ls-valid = 0
                   DISPLAY "lamplight: --until takes a time such as 18:30"
                       UPON SYSERR
                   MOVE 1 TO RETURN-CODE
                   GOBACK
               END-IF
               CALL "lp-zstring" USING ls-text ls-zero
               CALL "g_variant_new_string" USING BY REFERENCE ls-zero
                   RETURNING ls-parameter
               MOVE Z"start-until" TO ls-action
           END-IF

           CALL "g_variant_dict_lookup_value" USING BY VALUE l-options
               BY CONTENT Z"while-running" BY REFERENCE OMITTED
               RETURNING ls-value
           IF ls-value NOT = NULL
               CALL "g_variant_get_int32" USING BY VALUE ls-value
                   RETURNING ls-number
               CALL "g_variant_unref" USING BY VALUE ls-value
               IF ls-number < 1
                   DISPLAY "lamplight: --while-running takes a process ID"
                       UPON SYSERR
                   MOVE 1 TO RETURN-CODE
                   GOBACK
               END-IF
               CALL "g_variant_new_int32" USING BY VALUE ls-number
                   RETURNING ls-parameter
               MOVE Z"start-watching" TO ls-action
           END-IF

           CALL "g_variant_dict_contains" USING BY VALUE l-options
               BY CONTENT Z"off" RETURNING ls-number
           IF ls-number NOT = 0
               SET ls-parameter TO NULL
               MOVE Z"stop" TO ls-action
           END-IF

           IF ls-action = SPACES
               MOVE -1 TO RETURN-CODE
               GOBACK
           END-IF
           CALL "lp-remote-action" USING ls-action ls-parameter ls-answer
           MOVE ls-answer TO RETURN-CODE
           GOBACK.
       END PROGRAM lp-local-options.

      *> Call org.freedesktop.Application.ActivateAction on Lamplight.
      *> D-Bus starts Lamplight first when it does not run. l-answer is 0
      *> on success, else 1 after a message on the standard error.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-remote-action IS RECURSIVE.
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01  ls-bus              USAGE POINTER.
       01  ls-error            USAGE POINTER.
       01  ls-result           USAGE POINTER.
       01  ls-type             USAGE POINTER.
       01  ls-arguments        USAGE POINTER.
       01  ls-children.
           05  ls-child        USAGE POINTER OCCURS 3 TIMES.
       01  ls-wrapped.
           05  ls-wrap         USAGE POINTER OCCURS 1 TIMES.
       01  ls-message          PIC X(256).
       01  ls-length           BINARY-LONG.
       LINKAGE SECTION.
       01  l-action            PIC X(32).
       01  l-parameter         USAGE POINTER.
       01  l-answer            BINARY-LONG.
       01  l-gerror.
           05  l-domain        BINARY-LONG.
           05  l-code          BINARY-LONG.
           05  l-message       USAGE POINTER.
       PROCEDURE DIVISION USING l-action l-parameter l-answer.
           MOVE 1 TO l-answer
           SET ls-error TO NULL
      *>   2 is G_BUS_TYPE_SESSION.
           CALL "g_bus_get_sync" USING BY VALUE 2 BY REFERENCE OMITTED
               BY REFERENCE ls-error RETURNING ls-bus
           IF ls-bus = NULL
               PERFORM show-error
               GOBACK
           END-IF

           CALL "g_variant_new_string" USING BY REFERENCE l-action
               RETURNING ls-child(1)
           CALL "g_variant_type_new" USING BY CONTENT Z"v" RETURNING ls-type
           IF l-parameter = NULL
               CALL "g_variant_new_array" USING BY VALUE ls-type
                   BY REFERENCE OMITTED BY VALUE 0 RETURNING ls-child(2)
           ELSE
               CALL "g_variant_new_variant" USING BY VALUE l-parameter
                   RETURNING ls-wrap(1)
               CALL "g_variant_new_array" USING BY VALUE ls-type
                   BY REFERENCE ls-wrapped BY VALUE 1 RETURNING ls-child(2)
           END-IF
           CALL "g_variant_type_free" USING BY VALUE ls-type
           CALL "g_variant_type_new" USING BY CONTENT Z"{sv}" RETURNING ls-type
           CALL "g_variant_new_array" USING BY VALUE ls-type
               BY REFERENCE OMITTED BY VALUE 0 RETURNING ls-child(3)
           CALL "g_variant_type_free" USING BY VALUE ls-type
           CALL "g_variant_new_tuple" USING BY REFERENCE ls-children
               BY VALUE 3 RETURNING ls-arguments

           CALL "g_dbus_connection_call_sync" USING BY VALUE ls-bus
               BY CONTENT Z"io.github.collide2954.Lamplight"
               BY CONTENT Z"/io/github/collide2954/Lamplight"
               BY CONTENT Z"org.freedesktop.Application"
               BY CONTENT Z"ActivateAction"
               BY VALUE ls-arguments BY REFERENCE OMITTED BY VALUE 0
               BY VALUE -1 BY REFERENCE OMITTED BY REFERENCE ls-error
               RETURNING ls-result
           CALL "g_object_unref" USING BY VALUE ls-bus
           IF ls-result = NULL
               PERFORM show-error
               GOBACK
           END-IF
           CALL "g_variant_unref" USING BY VALUE ls-result
           MOVE 0 TO l-answer
           GOBACK.

       show-error.
           SET ADDRESS OF l-gerror TO ls-error
           CALL "lp-cstring" USING l-message ls-message ls-length
           DISPLAY "lamplight: " ls-message(1:ls-length) UPON SYSERR
           CALL "g_error_free" USING BY VALUE ls-error.
       END PROGRAM lp-remote-action.

      *> The About dialog, from the AppStream file in the resources.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-about IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       COPY "version.cpy".
       LOCAL-STORAGE SECTION.
       01  ls-dialog           USAGE POINTER.
       01  ls-version          PIC X(32).
       PROCEDURE DIVISION.
           STRING lp-version X"00" DELIMITED BY SIZE INTO ls-version
           CALL "adw_about_dialog_new_from_appdata" USING
               BY CONTENT Z"/io/github/collide2954/Lamplight/metainfo.xml"
               BY REFERENCE ls-version RETURNING ls-dialog
           CALL "adw_dialog_present" USING BY VALUE ls-dialog
               BY VALUE lp-window
           GOBACK.
       END PROGRAM lp-about.
