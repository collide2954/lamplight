       >>SOURCE FORMAT FREE
      *> SPDX-License-Identifier: GPL-3.0-or-later
      *>
      *> The block. GNOME does not blank the screen or suspend while an
      *> inhibitor of the session is held, and logind does not suspend on
      *> a closed lid while Lamplight holds its lid lock. Both end with
      *> the process, so a crash never leaves the computer awake.
      *>
      *> The reason that a block ends:
      *>   0 by hand, 1 after a time, 2 at a time, 3 the program exited,
      *>   4 the charger was unplugged.

       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-block-start IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       PROCEDURE DIVISION.
           IF lp-awake = 1
               GOBACK
           END-IF
      *>   A block that ends with a program needs the program first.
           IF lp-ending = 3 AND lp-pid = 0
               MOVE 1 TO lp-pending-start
               CALL "lp-window-open"
               CALL "lp-chooser-open"
               CALL "lp-block-publish"
               GOBACK
           END-IF
           MOVE 0 TO lp-pending-start
           MOVE 1 TO lp-awake
           MOVE 0 TO lp-on-battery
           CALL "time" USING BY REFERENCE lp-started-at
           CALL "g_application_hold" USING BY VALUE lp-app
           CALL "g_application_withdraw_notification" USING BY VALUE lp-app
               BY CONTENT Z"ended"
           CALL "lp-block-inhibit"
           CALL "lp-block-lid"
           CALL "lp-block-battery"
           CALL "lp-block-ending"
           CALL "lp-block-publish"
           GOBACK.
       END PROGRAM lp-block-start.

       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-block-stop IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       LINKAGE SECTION.
       01  l-reason            BINARY-LONG.
       PROCEDURE DIVISION USING l-reason.
           MOVE 0 TO lp-pending-start
           IF lp-awake = 0
               CALL "lp-block-publish"
               GOBACK
           END-IF
           MOVE 0 TO lp-awake
           CALL "lp-block-inhibit"
           CALL "lp-block-lid"
           CALL "lp-block-ending"
           CALL "g_application_release" USING BY VALUE lp-app
           IF l-reason > 0
               CALL "lp-notify-end" USING l-reason
           END-IF
           IF l-reason = 3
               MOVE 0 TO lp-pid
               MOVE SPACES TO lp-pid-name
           END-IF
           CALL "lp-block-publish"
           GOBACK.
       END PROGRAM lp-block-stop.

      *> A setting changed. Apply it to a block that runs.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-block-apply IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       LINKAGE SECTION.
       01  l-key               PIC X(256).
       PROCEDURE DIVISION USING l-key.
           IF lp-awake = 0
               GOBACK
           END-IF
           EVALUATE l-key
               WHEN "prevent"
                   CALL "lp-block-inhibit"
               WHEN "lid-closed"
                   CALL "lp-block-lid"
               WHEN "end-on-battery"
                   CALL "lp-block-battery"
               WHEN "ending"
               WHEN "length"
               WHEN "length-custom"
               WHEN "end-hour"
               WHEN "end-minute"
                   CALL "lp-block-ending"
           END-EVALUATE
           CALL "lp-block-publish"
           GOBACK.
       END PROGRAM lp-block-apply.

      *> Hold the inhibitor that the settings ask for, or none when no
      *> block runs. The new one is taken before the old one goes, so the
      *> screen cannot blank in between. The call goes to the session
      *> manager directly, because GTK leaves out the application ID,
      *> which GNOME needs to name Lamplight in the logout dialog.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-block-inhibit IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       LOCAL-STORAGE SECTION.
       01  ls-old              BINARY-LONG.
       01  ls-flags            BINARY-LONG.
       01  ls-bus              USAGE POINTER.
       01  ls-children.
           05  ls-child        USAGE POINTER OCCURS 4 TIMES.
       01  ls-arguments        USAGE POINTER.
       01  ls-result           USAGE POINTER.
       01  ls-cookie           USAGE POINTER.
       PROCEDURE DIVISION.
           MOVE lp-cookie TO ls-old
           MOVE 0 TO lp-cookie
           CALL "g_application_get_dbus_connection" USING BY VALUE lp-app
               RETURNING ls-bus
           IF ls-bus = NULL
               GOBACK
           END-IF
           IF lp-awake = 1
      *>       The flags of the session manager: 4 suspend, 8 idle.
               MOVE 4 TO ls-flags
               IF lp-prevent = 0
                   ADD 8 TO ls-flags
               END-IF
               CALL "g_variant_new_string" USING
                   BY CONTENT Z"io.github.collide2954.Lamplight"
                   RETURNING ls-child(1)
               CALL "g_variant_new_uint32" USING BY VALUE 0
                   RETURNING ls-child(2)
               CALL "g_variant_new_string" USING
                   BY CONTENT Z"Keep Awake is on" RETURNING ls-child(3)
               CALL "g_variant_new_uint32" USING BY VALUE ls-flags
                   RETURNING ls-child(4)
               CALL "g_variant_new_tuple" USING BY REFERENCE ls-children
                   BY VALUE 4 RETURNING ls-arguments
               PERFORM call-manager
               IF ls-result NOT = NULL
                   CALL "g_variant_get_child_value" USING BY VALUE ls-result
                       BY VALUE 0 RETURNING ls-cookie
                   CALL "g_variant_get_uint32" USING BY VALUE ls-cookie
                       RETURNING lp-cookie
                   CALL "g_variant_unref" USING BY VALUE ls-cookie
                   CALL "g_variant_unref" USING BY VALUE ls-result
               END-IF
           END-IF
           IF ls-old NOT = 0
               CALL "g_variant_new_uint32" USING BY VALUE ls-old
                   RETURNING ls-child(1)
               CALL "g_variant_new_tuple" USING BY REFERENCE ls-children
                   BY VALUE 1 RETURNING ls-arguments
               PERFORM call-manager-uninhibit
               IF ls-result NOT = NULL
                   CALL "g_variant_unref" USING BY VALUE ls-result
               END-IF
           END-IF
           GOBACK.

       call-manager.
           CALL "g_dbus_connection_call_sync" USING BY VALUE ls-bus
               BY CONTENT Z"org.gnome.SessionManager"
               BY CONTENT Z"/org/gnome/SessionManager"
               BY CONTENT Z"org.gnome.SessionManager"
               BY CONTENT Z"Inhibit"
               BY VALUE ls-arguments BY REFERENCE OMITTED BY VALUE 0
               BY VALUE -1 BY REFERENCE OMITTED BY REFERENCE OMITTED
               RETURNING ls-result.

       call-manager-uninhibit.
           CALL "g_dbus_connection_call_sync" USING BY VALUE ls-bus
               BY CONTENT Z"org.gnome.SessionManager"
               BY CONTENT Z"/org/gnome/SessionManager"
               BY CONTENT Z"org.gnome.SessionManager"
               BY CONTENT Z"Uninhibit"
               BY VALUE ls-arguments BY REFERENCE OMITTED BY VALUE 0
               BY VALUE -1 BY REFERENCE OMITTED BY REFERENCE OMITTED
               RETURNING ls-result.
       END PROGRAM lp-block-inhibit.

      *> Hold the lid lock of logind while a block runs and the setting
      *> asks for it. logind returns a file descriptor, and the lock ends
      *> when it is closed.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-block-lid IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       LOCAL-STORAGE SECTION.
       01  ls-children.
           05  ls-child        USAGE POINTER OCCURS 4 TIMES.
       01  ls-arguments        USAGE POINTER.
       01  ls-result           USAGE POINTER.
       01  ls-fd-list          USAGE POINTER.
       01  ls-handle           USAGE POINTER.
       01  ls-index            BINARY-LONG.
       PROCEDURE DIVISION.
           IF lp-awake = 1 AND lp-lid = 1
               IF lp-lid-fd < 0
                   PERFORM take-lock
               END-IF
           ELSE
               IF lp-lid-fd >= 0
                   CALL "g_close" USING BY VALUE lp-lid-fd
                       BY REFERENCE OMITTED
                   MOVE -1 TO lp-lid-fd
               END-IF
           END-IF
           GOBACK.

       take-lock.
           IF lp-system-bus = NULL
      *>       1 is G_BUS_TYPE_SYSTEM.
               CALL "g_bus_get_sync" USING BY VALUE 1 BY REFERENCE OMITTED
                   BY REFERENCE OMITTED RETURNING lp-system-bus
           END-IF
           IF lp-system-bus = NULL
               EXIT PARAGRAPH
           END-IF
           CALL "g_variant_new_string" USING BY CONTENT Z"handle-lid-switch"
               RETURNING ls-child(1)
           CALL "g_variant_new_string" USING BY CONTENT Z"Lamplight"
               RETURNING ls-child(2)
           CALL "g_variant_new_string" USING BY CONTENT Z"Keep Awake is on"
               RETURNING ls-child(3)
           CALL "g_variant_new_string" USING BY CONTENT Z"block"
               RETURNING ls-child(4)
           CALL "g_variant_new_tuple" USING BY REFERENCE ls-children
               BY VALUE 4 RETURNING ls-arguments
           SET ls-fd-list TO NULL
           CALL "g_dbus_connection_call_with_unix_fd_list_sync" USING
               BY VALUE lp-system-bus
               BY CONTENT Z"org.freedesktop.login1"
               BY CONTENT Z"/org/freedesktop/login1"
               BY CONTENT Z"org.freedesktop.login1.Manager"
               BY CONTENT Z"Inhibit"
               BY VALUE ls-arguments BY REFERENCE OMITTED BY VALUE 0
               BY VALUE -1 BY REFERENCE OMITTED BY REFERENCE ls-fd-list
               BY REFERENCE OMITTED BY REFERENCE OMITTED
               RETURNING ls-result
           IF ls-result = NULL OR ls-fd-list = NULL
               EXIT PARAGRAPH
           END-IF
           CALL "g_variant_get_child_value" USING BY VALUE ls-result
               BY VALUE 0 RETURNING ls-handle
           CALL "g_variant_get_handle" USING BY VALUE ls-handle
               RETURNING ls-index
           CALL "g_unix_fd_list_get" USING BY VALUE ls-fd-list
               BY VALUE ls-index BY REFERENCE OMITTED RETURNING lp-lid-fd
           CALL "g_variant_unref" USING BY VALUE ls-handle
           CALL "g_variant_unref" USING BY VALUE ls-result
           CALL "g_object_unref" USING BY VALUE ls-fd-list.
       END PROGRAM lp-block-lid.

      *> Set up the ending that the settings ask for: a timer that checks
      *> the time once a second, or a watch on the program. Any earlier
      *> timer or watch goes first.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-block-ending IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       COPY "tags.cpy".
       01  ws-program-gone     BINARY-LONG VALUE 3.
       LOCAL-STORAGE SECTION.
       01  ls-now              BINARY-DOUBLE.
       01  ls-hour             BINARY-LONG.
       01  ls-minute           BINARY-LONG.
       01  ls-second           BINARY-LONG.
       01  ls-seconds          BINARY-LONG.
       01  ls-fd               BINARY-LONG.
       PROCEDURE DIVISION.
           IF lp-tick-id NOT = 0
               CALL "g_source_remove" USING BY VALUE lp-tick-id
               MOVE 0 TO lp-tick-id
           END-IF
           IF lp-pid-source NOT = 0
               CALL "g_source_remove" USING BY VALUE lp-pid-source
               MOVE 0 TO lp-pid-source
           END-IF
           IF lp-pid-fd >= 0
               CALL "g_close" USING BY VALUE lp-pid-fd BY REFERENCE OMITTED
               MOVE -1 TO lp-pid-fd
           END-IF
           MOVE 0 TO lp-ends-at
           IF lp-awake = 0
               GOBACK
           END-IF

           CALL "time" USING BY REFERENCE ls-now
           EVALUATE lp-ending
               WHEN 1
                   COMPUTE lp-ends-at = ls-now + lp-length * lp-minute
                   CALL "lp_every_second" USING BY VALUE tag-tick
                       RETURNING lp-tick-id
               WHEN 2
                   CALL "lp-local-now" USING ls-hour ls-minute ls-second
                   CALL "lp-seconds-until" USING lp-end-hour lp-end-minute
                       ls-hour ls-minute ls-second ls-seconds
                   COMPUTE lp-ends-at = ls-now + ls-seconds
                   CALL "lp_every_second" USING BY VALUE tag-tick
                       RETURNING lp-tick-id
               WHEN 3
                   IF lp-pid > 0
                       CALL "pidfd_open" USING BY VALUE lp-pid BY VALUE 0
                           RETURNING ls-fd
                       IF ls-fd < 0
                           CALL "lp-block-stop" USING ws-program-gone
                       ELSE
                           MOVE ls-fd TO lp-pid-fd
                           CALL "lp_watch_fd" USING BY VALUE ls-fd
                               BY VALUE tag-program-exit
                               RETURNING lp-pid-source
                       END-IF
                   END-IF
           END-EVALUATE
           GOBACK.
       END PROGRAM lp-block-ending.

      *> Read the local clock time.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-local-now IS RECURSIVE.
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01  ls-now              BINARY-DOUBLE.
      *> struct tm of glibc starts with tm_sec, tm_min and tm_hour.
       01  ls-tm.
           05  ls-tm-second    BINARY-LONG.
           05  ls-tm-minute    BINARY-LONG.
           05  ls-tm-hour      BINARY-LONG.
           05  FILLER          PIC X(64).
       LINKAGE SECTION.
       01  l-hour              BINARY-LONG.
       01  l-minute            BINARY-LONG.
       01  l-second            BINARY-LONG.
       PROCEDURE DIVISION USING l-hour l-minute l-second.
           CALL "time" USING BY REFERENCE ls-now
           CALL "localtime_r" USING BY REFERENCE ls-now BY REFERENCE ls-tm
           MOVE ls-tm-hour TO l-hour
           MOVE ls-tm-minute TO l-minute
           MOVE ls-tm-second TO l-second
           GOBACK.
       END PROGRAM lp-local-now.

      *> Once a second during a block with an end time. RETURN-CODE 1
      *> keeps the timer, and 0 removes it.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-tick IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       LOCAL-STORAGE SECTION.
       01  ls-now              BINARY-DOUBLE.
       01  ls-reason           BINARY-LONG.
       PROCEDURE DIVISION.
           IF lp-awake = 0 OR lp-ends-at = 0
               MOVE 0 TO lp-tick-id
               MOVE 0 TO RETURN-CODE
               GOBACK
           END-IF
           CALL "time" USING BY REFERENCE ls-now
           IF ls-now >= lp-ends-at
      *>       The timer goes when this callback answers 0, so the stop
      *>       must not remove it a second time.
               MOVE 0 TO lp-tick-id
               MOVE lp-ending TO ls-reason
               CALL "lp-block-stop" USING ls-reason
               MOVE 0 TO RETURN-CODE
           ELSE
               CALL "lp-block-publish"
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK.
       END PROGRAM lp-tick.

      *> The watched program exited. Its watch goes when this callback
      *> answers 0.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-program-exited IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       01  ws-program-gone     BINARY-LONG VALUE 3.
       LINKAGE SECTION.
       01  l-fd                BINARY-LONG.
       PROCEDURE DIVISION USING l-fd.
           MOVE 0 TO lp-pid-source
           IF lp-pid-fd >= 0
               CALL "g_close" USING BY VALUE lp-pid-fd BY REFERENCE OMITTED
               MOVE -1 TO lp-pid-fd
           END-IF
           IF lp-awake = 1
               CALL "lp-block-stop" USING ws-program-gone
           ELSE
               MOVE 0 TO lp-pid
               MOVE SPACES TO lp-pid-name
               CALL "lp-window-sync"
           END-IF
           MOVE 0 TO RETURN-CODE
           GOBACK.
       END PROGRAM lp-program-exited.

      *> Watch UPower while a block runs that ends on battery.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-block-battery IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       COPY "tags.cpy".
       PROCEDURE DIVISION.
           IF lp-awake = 0 OR lp-end-battery = 0
               GOBACK
           END-IF
           IF lp-upower = NULL
               CALL "g_dbus_proxy_new_for_bus_sync" USING BY VALUE 1
                   BY VALUE 0 BY REFERENCE OMITTED
                   BY CONTENT Z"org.freedesktop.UPower"
                   BY CONTENT Z"/org/freedesktop/UPower"
                   BY CONTENT Z"org.freedesktop.UPower"
                   BY REFERENCE OMITTED BY REFERENCE OMITTED
                   RETURNING lp-upower
               IF lp-upower = NULL
                   GOBACK
               END-IF
               CALL "lp_connect" USING BY VALUE lp-upower
                   BY CONTENT Z"g-properties-changed"
                   BY VALUE shape-three BY VALUE tag-battery
           END-IF
           CALL "lp-read-battery" USING lp-on-battery
           GOBACK.
       END PROGRAM lp-block-battery.

       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-battery-changed IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       01  ws-unplugged        BINARY-LONG VALUE 4.
       LOCAL-STORAGE SECTION.
       01  ls-on-battery       BINARY-LONG.
       PROCEDURE DIVISION.
           CALL "lp-read-battery" USING ls-on-battery
           IF ls-on-battery = 1 AND lp-on-battery = 0
                   AND lp-awake = 1 AND lp-end-battery = 1
               MOVE 1 TO lp-on-battery
               CALL "lp-block-stop" USING ws-unplugged
           END-IF
           MOVE ls-on-battery TO lp-on-battery
           GOBACK.
       END PROGRAM lp-battery-changed.

       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-read-battery IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       LOCAL-STORAGE SECTION.
       01  ls-value            USAGE POINTER.
       LINKAGE SECTION.
       01  l-on-battery        BINARY-LONG.
       PROCEDURE DIVISION USING l-on-battery.
           MOVE 0 TO l-on-battery
           IF lp-upower = NULL
               GOBACK
           END-IF
           CALL "g_dbus_proxy_get_cached_property" USING BY VALUE lp-upower
               BY CONTENT Z"OnBattery" RETURNING ls-value
           IF ls-value NOT = NULL
               CALL "g_variant_get_boolean" USING BY VALUE ls-value
                   RETURNING l-on-battery
               CALL "g_variant_unref" USING BY VALUE ls-value
           END-IF
           GOBACK.
       END PROGRAM lp-read-battery.

      *> Write the status line, and send it and the state of the block to
      *> the actions, which D-Bus passes on to the Quick Settings toggle.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-block-publish IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       LOCAL-STORAGE SECTION.
       01  ls-status           PIC X(80).
       01  ls-now              BINARY-DOUBLE.
       01  ls-seconds          BINARY-LONG.
       01  ls-clock            PIC X(5).
       01  ls-zero             PIC X(257).
       01  ls-text             PIC X(256).
       01  ls-value            USAGE POINTER.
       PROCEDURE DIVISION.
           MOVE SPACES TO ls-status
           EVALUATE TRUE
               WHEN lp-awake = 0 AND lp-pending-start = 1
                   MOVE "Choose a program" TO ls-status
               WHEN lp-awake = 0
                   MOVE "Off" TO ls-status
               WHEN OTHER
                   EVALUATE lp-ending
                       WHEN 0
                           MOVE "Until turned off" TO ls-status
                       WHEN 1
                           CALL "time" USING BY REFERENCE ls-now
                           COMPUTE ls-seconds = lp-ends-at - ls-now
      *>                   The test minute is one second long, so the
      *>                   time left is counted in test minutes there.
                           COMPUTE ls-seconds = ls-seconds * 60 / lp-minute
                           CALL "lp-left-text" USING ls-seconds ls-status
                       WHEN 2
                           CALL "lp-clock-text" USING lp-end-hour lp-end-minute
                               ls-clock
                           STRING "Until " ls-clock DELIMITED BY SIZE
                               INTO ls-status
                       WHEN 3
                           IF lp-pid = 0
                               MOVE "Choose a program" TO ls-status
                           ELSE
                               STRING "Until " FUNCTION TRIM(lp-pid-name)
                                   " exits" DELIMITED BY SIZE INTO ls-status
                           END-IF
                   END-EVALUATE
           END-EVALUATE

           CALL "g_variant_new_boolean" USING BY VALUE lp-awake
               RETURNING ls-value
           CALL "g_simple_action_set_state" USING BY VALUE lp-act-awake
               BY VALUE ls-value
           IF ls-status NOT = lp-status
               MOVE ls-status TO lp-status
               MOVE ls-status TO ls-text
               CALL "lp-zstring" USING ls-text ls-zero
               CALL "g_variant_new_string" USING BY REFERENCE ls-zero
                   RETURNING ls-value
               CALL "g_simple_action_set_state" USING BY VALUE lp-act-status
                   BY VALUE ls-value
           END-IF
           CALL "lp-window-status"
           GOBACK.
       END PROGRAM lp-block-publish.

      *> Tell the user that a block ended by itself.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-notify-end IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       LOCAL-STORAGE SECTION.
       01  ls-body             PIC X(256).
       01  ls-zero             PIC X(257).
       01  ls-clock            PIC X(5).
       01  ls-notification     USAGE POINTER.
       LINKAGE SECTION.
       01  l-reason            BINARY-LONG.
       PROCEDURE DIVISION USING l-reason.
           MOVE SPACES TO ls-body
           EVALUATE l-reason
               WHEN 1
                   MOVE "The time ran out." TO ls-body
               WHEN 2
                   CALL "lp-clock-text" USING lp-end-hour lp-end-minute
                       ls-clock
                   STRING "It is " ls-clock "." DELIMITED BY SIZE
                       INTO ls-body
               WHEN 3
                   STRING FUNCTION TRIM(lp-pid-name) " exited."
                       DELIMITED BY SIZE INTO ls-body
               WHEN 4
                   MOVE "The charger was unplugged." TO ls-body
           END-EVALUATE
           CALL "lp-zstring" USING ls-body ls-zero
           CALL "g_notification_new" USING BY CONTENT Z"Keep Awake Ended"
               RETURNING ls-notification
           CALL "g_notification_set_body" USING BY VALUE ls-notification
               BY REFERENCE ls-zero
           CALL "g_application_send_notification" USING BY VALUE lp-app
               BY CONTENT Z"ended" BY VALUE ls-notification
           CALL "g_object_unref" USING BY VALUE ls-notification
           GOBACK.
       END PROGRAM lp-notify-end.

      *> The actions that start a block with a given ending. Each one
      *> writes the settings first, so the window, the toggle and the next
      *> block all show the same ending.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-start-for IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       LOCAL-STORAGE SECTION.
       01  ls-custom           BINARY-LONG.
       LINKAGE SECTION.
       01  l-minutes           BINARY-LONG.
       PROCEDURE DIVISION USING l-minutes.
           CALL "g_settings_delay" USING BY VALUE lp-settings
           IF l-minutes = 0
               CALL "g_settings_set_enum" USING BY VALUE lp-settings
                   BY CONTENT Z"ending" BY VALUE 0
           ELSE
               MOVE 1 TO ls-custom
               IF l-minutes = 30 OR 60 OR 120 OR 240 OR 480
                   MOVE 0 TO ls-custom
               END-IF
               CALL "g_settings_set_enum" USING BY VALUE lp-settings
                   BY CONTENT Z"ending" BY VALUE 1
               CALL "g_settings_set_uint" USING BY VALUE lp-settings
                   BY CONTENT Z"length" BY VALUE l-minutes
               CALL "g_settings_set_boolean" USING BY VALUE lp-settings
                   BY CONTENT Z"length-custom" BY VALUE ls-custom
           END-IF
           CALL "g_settings_apply" USING BY VALUE lp-settings
           CALL "lp-settings-load"
           CALL "lp-block-start"
           GOBACK.
       END PROGRAM lp-start-for.

       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-start-until IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       LOCAL-STORAGE SECTION.
       01  ls-hour             BINARY-LONG.
       01  ls-minute           BINARY-LONG.
       01  ls-valid            BINARY-LONG.
       LINKAGE SECTION.
       01  l-text              PIC X(256).
       PROCEDURE DIVISION USING l-text.
           CALL "lp-parse-clock" USING l-text ls-hour ls-minute ls-valid
           IF ls-valid = 0
               GOBACK
           END-IF
           CALL "g_settings_delay" USING BY VALUE lp-settings
           CALL "g_settings_set_enum" USING BY VALUE lp-settings
               BY CONTENT Z"ending" BY VALUE 2
           CALL "g_settings_set_int" USING BY VALUE lp-settings
               BY CONTENT Z"end-hour" BY VALUE ls-hour
           CALL "g_settings_set_int" USING BY VALUE lp-settings
               BY CONTENT Z"end-minute" BY VALUE ls-minute
           CALL "g_settings_apply" USING BY VALUE lp-settings
           CALL "lp-settings-load"
           CALL "lp-block-start"
           GOBACK.
       END PROGRAM lp-start-until.

       IDENTIFICATION DIVISION.
       PROGRAM-ID. lp-start-watching IS RECURSIVE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "state.cpy".
       LOCAL-STORAGE SECTION.
       01  ls-name             PIC X(64).
       01  ls-found            BINARY-LONG.
       LINKAGE SECTION.
       01  l-pid               BINARY-LONG.
       PROCEDURE DIVISION USING l-pid.
           CALL "lp-program-name" USING l-pid ls-name ls-found
           IF ls-found = 0
               GOBACK
           END-IF
           MOVE l-pid TO lp-pid
           MOVE ls-name TO lp-pid-name
           CALL "g_settings_set_enum" USING BY VALUE lp-settings
               BY CONTENT Z"ending" BY VALUE 3
           CALL "lp-settings-load"
           IF lp-awake = 1
               CALL "lp-block-ending"
               CALL "lp-block-publish"
           ELSE
               CALL "lp-block-start"
           END-IF
           CALL "lp-window-sync"
           GOBACK.
       END PROGRAM lp-start-watching.
