# SPDX-License-Identifier: GPL-3.0-or-later
# packaging/build.sh defines lamplight_version from meson.build.
%global app_id io.github.collide2954.Lamplight

Name:           lamplight
Version:        %{lamplight_version}
Release:        1%{?dist}
Summary:        Keep the computer awake
License:        GPL-3.0-or-later
URL:            https://github.com/collide2954/lamplight
Source0:        lamplight-%{version}.tar

BuildRequires:  appstream
BuildRequires:  desktop-file-utils
BuildRequires:  gcc
BuildRequires:  gnucobol
BuildRequires:  meson
BuildRequires:  pkgconfig(gio-unix-2.0)
BuildRequires:  pkgconfig(gtk4) >= 4.18
BuildRequires:  pkgconfig(libadwaita-1) >= 1.8

%description
Lamplight stops GNOME from blanking the screen and suspending the computer for as
long as you choose. A block ends by hand, after a time, at a clock time, when a
program exits, or when the charger is unplugged. The package also holds a GNOME
Shell extension with a Keep Awake toggle in Quick Settings. Lamplight is written
in COBOL.

%prep
%autosetup

%build
%meson
%meson_build

%install
%meson_install

%check
# The D-Bus tests need a display server, so the build runs the others.
%meson_test --no-suite dbus

%files
%license COPYING
%doc README.md
%{_bindir}/lamplight
%{_datadir}/applications/%{app_id}.desktop
%{_datadir}/dbus-1/services/%{app_id}.service
%{_datadir}/glib-2.0/schemas/%{app_id}.gschema.xml
%{_datadir}/gnome-shell/extensions/lamplight@collide2954.github.io/
%{_datadir}/icons/hicolor/scalable/apps/%{app_id}.svg
%{_datadir}/icons/hicolor/symbolic/apps/%{app_id}-symbolic.svg
%{_datadir}/metainfo/%{app_id}.metainfo.xml
