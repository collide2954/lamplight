# Lamplight

Lamplight keeps a GNOME desktop awake. While it is on, the computer does not suspend by itself, and the screen can also
stay on. It is written in COBOL, with a small file of C for the GTK callbacks. A lamp left on is a lamplight.

Lamplight is made for one computer, a ThinkPad T590 with Fedora Silverblue 45 and GNOME 51. Issues and pull requests
are off. The license, GPL 3.0 or later, permits forks.

![The Lamplight window, with Keep Awake on for one more hour](data/screenshots/window-light.png)

## Use

The window follows the Power page of GNOME Settings. Keep Awake turns a block on and off, and its subtitle shows the
time left. Under End, a block can end:

- when it is turned off by hand,
- after a length of 30 minutes up to 8 hours, or a custom number of minutes,
- at a time of day, such as 18:00,
- when a program exits, picked from a list of the programs of the current user,
- when the charger is unplugged, beside any of the endings above.

Keep Screen On also stops the screen from blanking and locking. With it off, the screen still locks, but the computer
keeps running. Stay Awake With Lid Closed keeps the computer on when the lid closes, for a long download or an outside
screen. A notification reports a block that ends by itself.

The Keep Awake toggle in Quick Settings does the same without the window. Its arrow opens a menu with the lengths, the
two switches and a row that opens the window. A block lasts after the window closes. Without a window or a block, Lamplight exits
after 10 seconds. Nothing runs between blocks.

From a terminal:

```bash
lamplight --for 90
```

```bash
lamplight --until 18:30
```

```bash
lamplight --while-running 4242
```

```bash
lamplight --off
```

## Install

The RPM comes from the private repository `silverblue-rpms`, which builds it from a pinned commit of this one. In that
repository:

```bash
./build.sh lamplight
```

```bash
rpm-ostree install ./out/lamplight-*.rpm
```

After the restart, the toggle needs its extension:

```bash
gnome-extensions enable lamplight@collide2954.github.io
```

GNOME loads the extension at the next login.

## Design

A block asks `org.gnome.SessionManager` for an inhibitor of suspend, and also of idle when Keep Screen On is on. With
the lid switch on, it also takes a `handle-lid-switch` lock from `systemd-logind`, which ends when Lamplight closes the file of the
lock. A program is watched through a `pidfd`, and the charger through the `OnBattery` property of `upower`.

The settings are in GSettings under `io.github.collide2954.Lamplight`, and the toggle reads them there. The toggle reads
the state of a block through the actions of the app on D-Bus. A click starts Lamplight by D-Bus activation when it is
not running.

| File | Content |
|:--|:--|
| `src/lamplight.cob` | The main program, the options and the start of the app |
| `src/event.cob` | The one entry for all signals, by number |
| `src/app.cob` | Actions, settings, terminal options and the About dialog |
| `src/block.cob` | The inhibitors, the lid lock, the endings, the status text and the notification |
| `src/window.cob` | The window and its rows |
| `src/chooser.cob` | The list of programs, read from `/proc` |
| `src/clock.cob` | The time left and the clock times, as text |
| `src/shim.c` | The C callbacks, which pass each signal to `src/event.cob` |
| `extension/` | The Quick Settings toggle, in JavaScript |

GnuCOBOL cannot receive a C callback with its own list of arguments, so `src/shim.c` turns each signal into a call with a
number. The file holds only straight calls, without branches or loops, and a test fails if one appears.

## Build

The toolbox needs GnuCOBOL and the headers of GTK 4 and libadwaita:

```bash
toolbox create -c lamplight --image registry.fedoraproject.org/fedora-toolbox:45
```

```bash
toolbox run -c lamplight sudo dnf install gnucobol gcc meson gtk4-devel libadwaita-devel desktop-file-utils appstream dbus-daemon python3-dbusmock python3-gobject weston
```

```bash
toolbox run -c lamplight bash -c 'meson setup build && meson test -C build'
```

The D-Bus tests run the app under a private session bus with mocks of the session manager, `systemd-logind`, `upower` and the
notifications, in a Weston without a screen. `packaging/build.sh` makes the RPM of the last commit in a container without
a network, in `packaging/out`. CI runs the build, the tests and ESLint on the extension for each commit.
