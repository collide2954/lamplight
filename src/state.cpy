      *> The state of Lamplight. Every program copies this record, and
      *> EXTERNAL makes it one record in memory for all of them.
       01  lp-state EXTERNAL.
      *> Objects of GLib and GTK.
           05  lp-app              USAGE POINTER.
           05  lp-settings         USAGE POINTER.
           05  lp-system-bus       USAGE POINTER.
           05  lp-upower           USAGE POINTER.
           05  lp-act-awake        USAGE POINTER.
           05  lp-act-status       USAGE POINTER.
      *> The window and its rows. NULL while no window is open.
           05  lp-window           USAGE POINTER.
           05  lp-builder          USAGE POINTER.
           05  lp-row-awake        USAGE POINTER.
           05  lp-row-prevent      USAGE POINTER.
           05  lp-row-lid          USAGE POINTER.
           05  lp-row-end          USAGE POINTER.
           05  lp-row-length       USAGE POINTER.
           05  lp-row-custom       USAGE POINTER.
           05  lp-spin-custom      USAGE POINTER.
           05  lp-row-time         USAGE POINTER.
           05  lp-spin-hour        USAGE POINTER.
           05  lp-spin-minute      USAGE POINTER.
           05  lp-row-program      USAGE POINTER.
           05  lp-row-battery      USAGE POINTER.
      *> The pages of the window, and the page that lists the running
      *> programs.
           05  lp-pages            USAGE POINTER.
           05  lp-chooser          USAGE POINTER.
           05  lp-chooser-list     USAGE POINTER.
           05  lp-chooser-search   USAGE POINTER.
      *> 1 while Lamplight itself changes the rows, so that their
      *> signals do not write the settings again.
           05  lp-syncing          BINARY-LONG.
      *> The block.
           05  lp-awake            BINARY-LONG.
           05  lp-cookie           BINARY-LONG.
           05  lp-lid-fd           BINARY-LONG.
           05  lp-tick-id          BINARY-LONG.
           05  lp-started-at       BINARY-DOUBLE.
           05  lp-ends-at          BINARY-DOUBLE.
           05  lp-on-battery       BINARY-LONG.
      *> Seconds in one minute. Tests set LAMPLIGHT_TEST_MINUTE to 1.
           05  lp-minute           BINARY-LONG.
      *> The settings, as read from GSettings.
      *>   lp-prevent: 0 idle and suspend, 1 suspend only
      *>   lp-ending:  0 by hand, 1 after a time, 2 at a time,
      *>               3 when a program exits
           05  lp-prevent          BINARY-LONG.
           05  lp-lid              BINARY-LONG.
           05  lp-ending           BINARY-LONG.
           05  lp-length           BINARY-LONG.
           05  lp-length-custom    BINARY-LONG.
           05  lp-end-hour         BINARY-LONG.
           05  lp-end-minute       BINARY-LONG.
           05  lp-end-battery      BINARY-LONG.
      *> The program that ends the block when it exits.
           05  lp-pid              BINARY-LONG.
           05  lp-pid-fd           BINARY-LONG.
           05  lp-pid-source       BINARY-LONG.
           05  lp-pid-name         PIC X(64).
      *> 1 when the block starts as soon as a program is chosen.
           05  lp-pending-start    BINARY-LONG.
      *> The line that the window and the Quick Settings toggle show.
           05  lp-status           PIC X(80).
