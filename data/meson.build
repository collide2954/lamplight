# SPDX-License-Identifier: GPL-3.0-or-later
metainfo_source = files(app_id + '.metainfo.xml')
desktop_file = files(app_id + '.desktop')
schema_file = files(app_id + '.gschema.xml')

install_data(desktop_file, install_dir: get_option('datadir') / 'applications')
install_data(metainfo_source, install_dir: get_option('datadir') / 'metainfo')
install_data(schema_file, install_dir: get_option('datadir') / 'glib-2.0' / 'schemas')
configure_file(
  input: app_id + '.service.in',
  output: app_id + '.service',
  configuration: {'bindir': get_option('prefix') / get_option('bindir')},
  install_dir: get_option('datadir') / 'dbus-1' / 'services',
)
install_data('icons' / app_id + '.svg',
  install_dir: get_option('datadir') / 'icons' / 'hicolor' / 'scalable' / 'apps')
install_data('icons' / app_id + '-symbolic.svg',
  install_dir: get_option('datadir') / 'icons' / 'hicolor' / 'symbolic' / 'apps')

# The schema compiled in the build folder, for tests and for a run without install.
compiled_schemas = custom_target('gschemas.compiled',
  input: schema_file,
  output: 'gschemas.compiled',
  command: [find_program('glib-compile-schemas'), '--strict',
            '--targetdir', meson.current_build_dir(), meson.current_source_dir()],
  build_by_default: true,
)
