#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Run Lamplight against mock services on private buses: the GNOME session manager, logind,
UPower and the notifications of GTK. A headless Weston gives GTK a display.

Usage: test_dbus.py LAMPLIGHT SCHEMA_DIR. Exits with 77, which Meson reports as a skip, when
python-dbusmock or Weston is missing.
"""

import os
import shutil
import subprocess
import sys
import tempfile
import time
import unittest

try:
    import dbus
    import dbusmock
except ImportError:
    sys.exit(77)
if not shutil.which("weston"):
    sys.exit(77)

LAMPLIGHT, SCHEMA_DIR = sys.argv[1], sys.argv[2]
APP_ID = "io.github.collide2954.Lamplight"
APP_PATH = "/io/github/collide2954/Lamplight"
COOKIE = 7


def wait_for(check, timeout=5.0):
    """Return True as soon as check() is true, or False after the timeout."""
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        if check():
            return True
        time.sleep(0.05)
    return False


class LamplightTest(dbusmock.DBusTestCase):
    @classmethod
    def setUpClass(cls):
        cls.home = tempfile.TemporaryDirectory()
        runtime = os.path.join(cls.home.name, "runtime")
        os.mkdir(runtime, 0o700)
        os.environ["XDG_RUNTIME_DIR"] = runtime
        os.environ["XDG_CONFIG_HOME"] = os.path.join(cls.home.name, "config")
        cls.weston = subprocess.Popen(
            ["weston", "--backend=headless", "--renderer=pixman", "--socket=wl-test",
             "--idle-time=0", "--shell=kiosk"],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if not wait_for(lambda: os.path.exists(os.path.join(runtime, "wl-test"))):
            raise RuntimeError("Weston did not start")

        cls.start_session_bus()
        cls.start_system_bus()
        cls.session = cls.get_dbus(system_bus=False)
        cls.system = cls.get_dbus(system_bus=True)

        cls.manager_process = cls.spawn_server(
            "org.gnome.SessionManager", "/org/gnome/SessionManager",
            "org.gnome.SessionManager", system_bus=False, stdout=subprocess.DEVNULL)
        cls.manager = dbus.Interface(
            cls.session.get_object("org.gnome.SessionManager", "/org/gnome/SessionManager"),
            dbusmock.MOCK_IFACE)
        cls.manager.AddMethods("org.gnome.SessionManager", [
            ("Inhibit", "susu", "u", f"ret = {COOKIE}"),
            ("Uninhibit", "u", "", ""),
        ])

        cls.notifications_process = cls.spawn_server(
            "org.gtk.Notifications", "/org/gtk/Notifications", "org.gtk.Notifications",
            system_bus=False, stdout=subprocess.DEVNULL)
        cls.notifications = dbus.Interface(
            cls.session.get_object("org.gtk.Notifications", "/org/gtk/Notifications"),
            dbusmock.MOCK_IFACE)
        cls.notifications.AddMethods("org.gtk.Notifications", [
            ("AddNotification", "ssa{sv}", "", ""),
            ("RemoveNotification", "ss", "", ""),
        ])

        cls.logind_process, _ = cls.spawn_server_template(
            "logind", {}, stdout=subprocess.DEVNULL)
        cls.logind = cls.system.get_object("org.freedesktop.login1", "/org/freedesktop/login1")
        cls.upower_process, cls.upower = cls.spawn_server_template(
            "upower", {"OnBattery": False}, stdout=subprocess.DEVNULL)

    @classmethod
    def tearDownClass(cls):
        for process in (cls.manager_process, cls.notifications_process,
                        cls.logind_process, cls.upower_process):
            process.terminate()
            process.wait()
        cls.weston.terminate()
        cls.weston.wait()
        super().tearDownClass()
        cls.home.cleanup()

    def setUp(self):
        self.manager.ClearCalls()
        self.notifications.ClearCalls()
        self.set_on_battery(False)
        environment = dict(os.environ,
                           GSETTINGS_SCHEMA_DIR=SCHEMA_DIR,
                           GSETTINGS_BACKEND="keyfile",
                           LAMPLIGHT_TEST_MINUTE="1",
                           WAYLAND_DISPLAY="wl-test",
                           GDK_BACKEND="wayland",
                           GTK_A11Y="none",
                           GSK_RENDERER="cairo")
        self.settings_file = os.path.join(os.environ["XDG_CONFIG_HOME"], "glib-2.0",
                                          "settings", "keyfile")
        os.makedirs(os.path.dirname(self.settings_file), exist_ok=True)
        with open(self.settings_file, "w", encoding="utf-8") as keyfile:
            keyfile.write("[io/github/collide2954/Lamplight]\n"
                          "lid-closed=true\nend-on-battery=true\n")
        self.app = subprocess.Popen([LAMPLIGHT, "--gapplication-service"], env=environment)
        self.environment = environment
        self.assertTrue(wait_for(lambda: self.session.name_has_owner(APP_ID)))

    def tearDown(self):
        if self.app.poll() is None:
            self.activate("quit")
            self.app.wait(timeout=5)
        self.assertEqual(self.app.returncode, 0)

    # Helpers

    def activate(self, name, parameter=None):
        application = dbus.Interface(self.session.get_object(APP_ID, APP_PATH),
                                     "org.freedesktop.Application")
        parameters = dbus.Array([parameter] if parameter is not None else [], signature="v")
        application.ActivateAction(name, parameters, dbus.Dictionary({}, signature="sv"))

    def state(self, name):
        actions = dbus.Interface(self.session.get_object(APP_ID, APP_PATH), "org.gtk.Actions")
        return actions.Describe(name)[2][0]

    def calls(self, mock, method):
        return [args for _, name, args in mock.GetCalls() if name == method]

    def lid_locks(self):
        manager = dbus.Interface(self.logind, "org.freedesktop.login1.Manager")
        return [i for i in manager.ListInhibitors() if i[0] == "handle-lid-switch"]

    def set_on_battery(self, on_battery):
        dbus.Interface(self.upower, dbus.PROPERTIES_IFACE).Set(
            "org.freedesktop.UPower", "OnBattery", dbus.Boolean(on_battery))

    def notification_bodies(self):
        return [str(args[2]["body"]) for args in self.calls(self.notifications, "AddNotification")]

    def run_cli(self, *arguments):
        return subprocess.run([LAMPLIGHT, *arguments], env=self.environment,
                              capture_output=True, text=True, timeout=10)

    # Tests

    def test_toggle_holds_and_releases_the_inhibitors(self):
        self.activate("awake")
        self.assertTrue(wait_for(lambda: self.state("awake")))
        inhibit = self.calls(self.manager, "Inhibit")
        self.assertEqual(len(inhibit), 1)
        self.assertEqual(str(inhibit[0][0]), APP_ID)
        self.assertEqual(int(inhibit[0][3]), 4 + 8)
        self.assertEqual(len(self.lid_locks()), 1)
        self.assertEqual(self.state("status"), "1 h left")

        self.activate("awake")
        self.assertTrue(wait_for(lambda: not self.state("awake")))
        self.assertEqual([int(a[0]) for a in self.calls(self.manager, "Uninhibit")], [COOKIE])
        self.assertTrue(wait_for(lambda: not self.lid_locks()))
        self.assertEqual(self.state("status"), "Off")
        self.assertEqual(self.notification_bodies(), [])

    def test_block_ends_after_its_length(self):
        self.activate("start-for", dbus.UInt32(2))
        self.assertTrue(wait_for(lambda: self.state("awake")))
        self.assertTrue(wait_for(lambda: not self.state("awake"), timeout=6))
        self.assertEqual(self.notification_bodies(), ["The time ran out."])

    def test_block_ends_when_the_program_exits(self):
        sleeper = subprocess.Popen(["sleep", "1.5"])
        self.activate("start-watching", dbus.Int32(sleeper.pid))
        self.assertTrue(wait_for(lambda: self.state("awake")))
        self.assertEqual(self.state("status"), "Until sleep exits")
        sleeper.wait()
        self.assertTrue(wait_for(lambda: not self.state("awake")))
        self.assertEqual(self.notification_bodies(), ["sleep exited."])

    def test_block_ends_when_the_charger_is_unplugged(self):
        self.activate("start-for", dbus.UInt32(30))
        self.assertTrue(wait_for(lambda: self.state("awake")))
        self.set_on_battery(True)
        self.assertTrue(wait_for(lambda: not self.state("awake")))
        self.assertEqual(self.notification_bodies(), ["The charger was unplugged."])

    def test_command_line(self):
        self.assertEqual(self.run_cli("--for", "5").returncode, 0)
        self.assertTrue(wait_for(lambda: self.state("awake")))
        self.assertEqual(self.state("status"), "5 min left")
        self.assertEqual(self.run_cli("--until", "23:59").returncode, 0)
        self.assertTrue(wait_for(lambda: self.state("status") == "Until 23:59"))
        self.assertEqual(self.run_cli("--off").returncode, 0)
        self.assertTrue(wait_for(lambda: not self.state("awake")))

        bad = self.run_cli("--until", "25:00")
        self.assertEqual(bad.returncode, 1)
        self.assertIn("18:30", bad.stderr)
        self.assertEqual(self.run_cli("--for", "1441").returncode, 1)

    def test_quit_ends_the_block(self):
        self.activate("start-for", dbus.UInt32(30))
        self.assertTrue(wait_for(lambda: self.state("awake")))
        self.activate("quit")
        self.app.wait(timeout=5)
        self.assertEqual(len(self.calls(self.manager, "Uninhibit")), 1)
        self.assertTrue(wait_for(lambda: not self.lid_locks()))


if __name__ == "__main__":
    unittest.main(argv=sys.argv[:1], verbosity=2)
