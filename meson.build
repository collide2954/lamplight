# SPDX-License-Identifier: GPL-3.0-or-later
project('lamplight', 'c',
  version: '2026.12.30',
  license: 'GPL-3.0-or-later',
  meson_version: '>= 1.3.0',
  default_options: ['warning_level=2', 'c_std=gnu11'],
)

app_id = 'io.github.collide2954.Lamplight'
gnome = import('gnome')
cc = meson.get_compiler('c')
cobc = find_program('cobc')

gtk = dependency('gtk4', version: '>= 4.18')
adw = dependency('libadwaita-1', version: '>= 1.8')
gio_unix = dependency('gio-unix-2.0')
cob = cc.find_library('cob')

subdir('data')
subdir('src')
subdir('extension')
subdir('tests')

gnome.post_install(
  glib_compile_schemas: true,
  gtk_update_icon_cache: true,
  update_desktop_database: true,
)
