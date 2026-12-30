       >>SOURCE FORMAT FREE
      *> SPDX-License-Identifier: GPL-3.0-or-later
      *>
      *> The window. Its rows write the settings, and a change of the
      *> settings fills the rows again through lp-window-sync. The window
      *> holds no state of its own.

       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-window-open IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       COPY "tags.cpy".
       PROCEDURE DIVISION.
           IF lp-window NOT = NULL
               CALL "gtk_window_present" USING BY VALUE lp-window
               GOBACK
           END-IF
           CALL "gtk_builder_new_from_resource" USING
               BY CONTENT Z"/io/github/collide2954/Lamplight/window.ui"
               RETURNING lp-builder
           CALL "gtk_builder_get_object" USING BY VALUE lp-builder
               BY CONTENT Z"window" RETURNING lp-window
           CALL "gtk_builder_get_object" USING BY VALUE lp-builder
               BY CONTENT Z"awake" RETURNING lp-row-awake
           CALL "gtk_builder_get_object" USING BY VALUE lp-builder
               BY CONTENT Z"prevent" RETURNING lp-row-prevent
           CALL "gtk_builder_get_object" USING BY VALUE lp-builder
               BY CONTENT Z"lid" RETURNING lp-row-lid
           CALL "gtk_builder_get_object" USING BY VALUE lp-builder
               BY CONTENT Z"end" RETURNING lp-row-end
           CALL "gtk_builder_get_object" USING BY VALUE lp-builder
               BY CONTENT Z"length" RETURNING lp-row-length
           CALL "gtk_builder_get_object" USING BY VALUE lp-builder
               BY CONTENT Z"custom" RETURNING lp-row-custom
           CALL "gtk_builder_get_object" USING BY VALUE lp-builder
               BY CONTENT Z"custom_spin" RETURNING lp-spin-custom
           CALL "gtk_builder_get_object" USING BY VALUE lp-builder
               BY CONTENT Z"time" RETURNING lp-row-time
           CALL "gtk_builder_get_object" USING BY VALUE lp-builder
               BY CONTENT Z"hour" RETURNING lp-spin-hour
           CALL "gtk_builder_get_object" USING BY VALUE lp-builder
               BY CONTENT Z"minute" RETURNING lp-spin-minute
           CALL "gtk_builder_get_object" USING BY VALUE lp-builder
               BY CONTENT Z"program" RETURNING lp-row-program
           CALL "gtk_builder_get_object" USING BY VALUE lp-builder
               BY CONTENT Z"battery" RETURNING lp-row-battery
           CALL "gtk_builder_get_object" USING BY VALUE lp-builder
               BY CONTENT Z"pages" RETURNING lp-pages
           CALL "gtk_builder_get_object" USING BY VALUE lp-builder
               BY CONTENT Z"programs" RETURNING lp-chooser
           CALL "gtk_builder_get_object" USING BY VALUE lp-builder
               BY CONTENT Z"list" RETURNING lp-chooser-list
           CALL "gtk_builder_get_object" USING BY VALUE lp-builder
               BY CONTENT Z"search" RETURNING lp-chooser-search
           CALL "gtk_window_set_application" USING BY VALUE lp-window
               BY VALUE lp-app
           CALL "lp-chooser-setup"

      *>   The spin buttons show two digits before the first change.
           CALL "lp_connect" USING BY VALUE lp-spin-hour BY CONTENT Z"output"
               BY VALUE shape-one-answer BY VALUE tag-spin-output
           CALL "lp_connect" USING BY VALUE lp-spin-minute
               BY CONTENT Z"output"
               BY VALUE shape-one-answer BY VALUE tag-spin-output
           CALL "lp-window-sync"

           CALL "lp_connect" USING BY VALUE lp-window BY CONTENT Z"destroy"
               BY VALUE shape-one BY VALUE tag-window-gone
           CALL "lp_connect" USING BY VALUE lp-row-awake
               BY CONTENT Z"notify::active"
               BY VALUE shape-two BY VALUE tag-row-awake
           CALL "lp_connect" USING BY VALUE lp-row-prevent
               BY CONTENT Z"notify::active"
               BY VALUE shape-two BY VALUE tag-row-prevent
           CALL "lp_connect" USING BY VALUE lp-row-lid
               BY CONTENT Z"notify::active"
               BY VALUE shape-two BY VALUE tag-row-lid
           CALL "lp_connect" USING BY VALUE lp-row-end
               BY CONTENT Z"notify::selected"
               BY VALUE shape-two BY VALUE tag-row-end
           CALL "lp_connect" USING BY VALUE lp-row-length
               BY CONTENT Z"notify::selected"
               BY VALUE shape-two BY VALUE tag-row-length
           CALL "lp_connect" USING BY VALUE lp-spin-custom
               BY CONTENT Z"value-changed"
               BY VALUE shape-one BY VALUE tag-row-custom
           CALL "lp_connect" USING BY VALUE lp-spin-hour
               BY CONTENT Z"value-changed"
               BY VALUE shape-one BY VALUE tag-spin-time
           CALL "lp_connect" USING BY VALUE lp-spin-minute
               BY CONTENT Z"value-changed"
               BY VALUE shape-one BY VALUE tag-spin-time
           CALL "lp_connect" USING BY VALUE lp-row-program
               BY CONTENT Z"activated"
               BY VALUE shape-one BY VALUE tag-row-program
           CALL "lp_connect" USING BY VALUE lp-row-battery
               BY CONTENT Z"notify::active"
               BY VALUE shape-two BY VALUE tag-row-battery
           CALL "gtk_window_present" USING BY VALUE lp-window
           GOBACK.
       END PROGRAM lp-window-open.

      *> The window was destroyed, and its pages with it.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-window-gone IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       PROCEDURE DIVISION.
           SET lp-window lp-row-awake lp-row-prevent lp-row-lid
               lp-row-end lp-row-length lp-row-custom lp-spin-custom
               lp-row-time
               lp-spin-hour lp-spin-minute lp-row-program
               lp-row-battery lp-pages lp-chooser lp-chooser-list
               lp-chooser-search TO NULL
           IF lp-builder NOT = NULL
               CALL "g_object_unref" USING BY VALUE lp-builder
               SET lp-builder TO NULL
           END-IF
           CALL "lp-chooser-gone"
           GOBACK.
       END PROGRAM lp-window-gone.

      *> Fill every row from the state.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-window-sync IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       LOCAL-STORAGE SECTION.
       01  ls-was-syncing      BINARY-LONG.
       01  ls-index            BINARY-LONG.
       01  ls-visible          BINARY-LONG.
       01  ls-number           COMP-2.
       01  ls-text             PIC X(256).
       01  ls-zero             PIC X(257).
       PROCEDURE DIVISION.
           IF lp-window = NULL
               GOBACK
           END-IF
           MOVE lp-syncing TO ls-was-syncing
           MOVE 1 TO lp-syncing

           CALL "lp-window-status"
      *>   Keep Screen On is the first value of prevent, which is 0.
           MOVE 0 TO ls-visible
           IF lp-prevent = 0
               MOVE 1 TO ls-visible
           END-IF
           CALL "adw_switch_row_set_active" USING BY VALUE lp-row-prevent
               BY VALUE ls-visible
           CALL "adw_switch_row_set_active" USING BY VALUE lp-row-lid
               BY VALUE lp-lid
           CALL "adw_combo_row_set_selected" USING BY VALUE lp-row-end
               BY VALUE lp-ending

           EVALUATE TRUE
               WHEN lp-length-custom = 1
                   MOVE 5 TO ls-index
               WHEN lp-length = 30
                   MOVE 0 TO ls-index
               WHEN lp-length = 60
                   MOVE 1 TO ls-index
               WHEN lp-length = 120
                   MOVE 2 TO ls-index
               WHEN lp-length = 240
                   MOVE 3 TO ls-index
               WHEN lp-length = 480
                   MOVE 4 TO ls-index
               WHEN OTHER
                   MOVE 5 TO ls-index
           END-EVALUATE
           CALL "adw_combo_row_set_selected" USING BY VALUE lp-row-length
               BY VALUE ls-index
           IF ls-index = 5
               MOVE lp-length TO ls-number
               CALL "gtk_spin_button_set_value" USING BY VALUE lp-spin-custom
                   BY VALUE ls-number
           END-IF
           MOVE lp-end-hour TO ls-number
           CALL "gtk_spin_button_set_value" USING BY VALUE lp-spin-hour
               BY VALUE ls-number
           MOVE lp-end-minute TO ls-number
           CALL "gtk_spin_button_set_value" USING BY VALUE lp-spin-minute
               BY VALUE ls-number

           IF lp-pid = 0
               MOVE "None" TO ls-text
           ELSE
               MOVE lp-pid-name TO ls-text
           END-IF
           CALL "lp-zstring" USING ls-text ls-zero
           CALL "adw_action_row_set_subtitle" USING BY VALUE lp-row-program
               BY REFERENCE ls-zero
           CALL "adw_switch_row_set_active" USING BY VALUE lp-row-battery
               BY VALUE lp-end-battery

      *>   Only the rows of the chosen ending show.
           MOVE 0 TO ls-visible
           IF lp-ending = 1
               MOVE 1 TO ls-visible
           END-IF
           CALL "gtk_widget_set_visible" USING BY VALUE lp-row-length
               BY VALUE ls-visible
           IF ls-index NOT = 5
               MOVE 0 TO ls-visible
           END-IF
           CALL "gtk_widget_set_visible" USING BY VALUE lp-row-custom
               BY VALUE ls-visible
           MOVE 0 TO ls-visible
           IF lp-ending = 2
               MOVE 1 TO ls-visible
           END-IF
           CALL "gtk_widget_set_visible" USING BY VALUE lp-row-time
               BY VALUE ls-visible
           MOVE 0 TO ls-visible
           IF lp-ending = 3
               MOVE 1 TO ls-visible
           END-IF
           CALL "gtk_widget_set_visible" USING BY VALUE lp-row-program
               BY VALUE ls-visible

           MOVE ls-was-syncing TO lp-syncing
           GOBACK.
       END PROGRAM lp-window-sync.

      *> The switch and its status line, which change once a minute
      *> during a block.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-window-status IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       LOCAL-STORAGE SECTION.
       01  ls-was-syncing      BINARY-LONG.
       01  ls-active           BINARY-LONG.
       01  ls-text             PIC X(256).
       01  ls-zero             PIC X(257).
       PROCEDURE DIVISION.
           IF lp-window = NULL
               GOBACK
           END-IF
           MOVE lp-syncing TO ls-was-syncing
           MOVE 1 TO lp-syncing
      *>   A block that waits for its program shows the switch as on.
           MOVE lp-awake TO ls-active
           IF lp-pending-start = 1
               MOVE 1 TO ls-active
           END-IF
           CALL "adw_switch_row_set_active" USING BY VALUE lp-row-awake
               BY VALUE ls-active
           MOVE lp-status TO ls-text
           CALL "lp-zstring" USING ls-text ls-zero
           CALL "adw_action_row_set_subtitle" USING BY VALUE lp-row-awake
               BY REFERENCE ls-zero
           MOVE ls-was-syncing TO lp-syncing
           GOBACK.
       END PROGRAM lp-window-status.

      *> The user changed a row.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-window-changed IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       COPY "tags.cpy".
       01  ws-by-hand          BINARY-LONG VALUE 0.
       01  ws-lengths.
           05  FILLER          BINARY-LONG VALUE 30.
           05  FILLER          BINARY-LONG VALUE 60.
           05  FILLER          BINARY-LONG VALUE 120.
           05  FILLER          BINARY-LONG VALUE 240.
           05  FILLER          BINARY-LONG VALUE 480.
       01  ws-length-table REDEFINES ws-lengths.
           05  ws-length       BINARY-LONG OCCURS 5 TIMES.
       LOCAL-STORAGE SECTION.
       01  ls-value            BINARY-LONG.
       01  ls-minute           BINARY-LONG.
       LINKAGE SECTION.
       01  l-tag               BINARY-LONG.
       01  l-row               USAGE POINTER.
       PROCEDURE DIVISION USING l-tag l-row.
           EVALUATE l-tag
               WHEN tag-row-awake
                   CALL "adw_switch_row_get_active" USING BY VALUE l-row
                       RETURNING ls-value
                   IF ls-value = 1
                       CALL "lp-block-start"
                   ELSE
                       CALL "lp-block-stop" USING ws-by-hand
                   END-IF
               WHEN tag-row-prevent
                   CALL "adw_switch_row_get_active" USING BY VALUE l-row
                       RETURNING ls-value
                   COMPUTE ls-value = 1 - ls-value
                   CALL "g_settings_set_enum" USING BY VALUE lp-settings
                       BY CONTENT Z"prevent" BY VALUE ls-value
               WHEN tag-row-lid
                   CALL "adw_switch_row_get_active" USING BY VALUE l-row
                       RETURNING ls-value
                   CALL "g_settings_set_boolean" USING BY VALUE lp-settings
                       BY CONTENT Z"lid-closed" BY VALUE ls-value
               WHEN tag-row-end
                   CALL "adw_combo_row_get_selected" USING BY VALUE l-row
                       RETURNING ls-value
                   CALL "g_settings_set_enum" USING BY VALUE lp-settings
                       BY CONTENT Z"ending" BY VALUE ls-value
               WHEN tag-row-length
                   CALL "adw_combo_row_get_selected" USING BY VALUE l-row
                       RETURNING ls-value
                   CALL "g_settings_delay" USING BY VALUE lp-settings
                   IF ls-value < 5
                       ADD 1 TO ls-value
                       CALL "g_settings_set_uint" USING BY VALUE lp-settings
                           BY CONTENT Z"length"
                           BY VALUE ws-length(ls-value)
                       CALL "g_settings_set_boolean" USING
                           BY VALUE lp-settings
                           BY CONTENT Z"length-custom" BY VALUE 0
                   ELSE
                       PERFORM read-custom
                       CALL "g_settings_set_uint" USING BY VALUE lp-settings
                           BY CONTENT Z"length" BY VALUE ls-value
                       CALL "g_settings_set_boolean" USING
                           BY VALUE lp-settings
                           BY CONTENT Z"length-custom" BY VALUE 1
                   END-IF
                   CALL "g_settings_apply" USING BY VALUE lp-settings
               WHEN tag-row-custom
                   PERFORM read-custom
                   CALL "g_settings_set_uint" USING BY VALUE lp-settings
                       BY CONTENT Z"length" BY VALUE ls-value
               WHEN tag-spin-time
                   CALL "gtk_spin_button_get_value_as_int" USING
                       BY VALUE lp-spin-hour RETURNING ls-value
                   CALL "gtk_spin_button_get_value_as_int" USING
                       BY VALUE lp-spin-minute RETURNING ls-minute
                   CALL "g_settings_delay" USING BY VALUE lp-settings
                   CALL "g_settings_set_int" USING BY VALUE lp-settings
                       BY CONTENT Z"end-hour" BY VALUE ls-value
                   CALL "g_settings_set_int" USING BY VALUE lp-settings
                       BY CONTENT Z"end-minute" BY VALUE ls-minute
                   CALL "g_settings_apply" USING BY VALUE lp-settings
               WHEN tag-row-program
                   CALL "lp-chooser-open"
               WHEN tag-row-battery
                   CALL "adw_switch_row_get_active" USING BY VALUE l-row
                       RETURNING ls-value
                   CALL "g_settings_set_boolean" USING BY VALUE lp-settings
                       BY CONTENT Z"end-on-battery" BY VALUE ls-value
           END-EVALUATE
           GOBACK.

       read-custom.
           CALL "gtk_spin_button_get_value_as_int" USING
               BY VALUE lp-spin-custom RETURNING ls-value.
       END PROGRAM lp-window-changed.

      *> Show a spin button's value with two digits, as in 08:05.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-spin-output IS RECURSIVE.
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01  ls-value            BINARY-LONG.
       01  ls-digits           PIC 99.
       01  ls-zero             PIC X(3).
       LINKAGE SECTION.
       01  l-spin              USAGE POINTER.
       PROCEDURE DIVISION USING l-spin.
           CALL "gtk_spin_button_get_value_as_int" USING BY VALUE l-spin
               RETURNING ls-value
           MOVE ls-value TO ls-digits
           STRING ls-digits X"00" DELIMITED BY SIZE INTO ls-zero
           CALL "gtk_editable_set_text" USING BY VALUE l-spin
               BY REFERENCE ls-zero
           GOBACK.
       END PROGRAM lp-spin-output.
