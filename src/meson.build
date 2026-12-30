# SPDX-License-Identifier: GPL-3.0-or-later
version_cpy = configure_file(
  input: 'version.cpy.in',
  output: 'version.cpy',
  configuration: {'VERSION': meson.project_version()},
)

copybooks = files('state.cpy', 'tags.cpy')
cobol_flags = [
  '-free', '-fstatic-call', '-g', '-O', '-A', '-fPIC',
  '-I', meson.current_source_dir(), '-I', meson.current_build_dir(),
]

# cobc writes one header for each program in a file, which Meson cannot name,
# so each COBOL file goes straight to an object file.
cobol_objects = []
foreach name : ['event', 'app', 'block', 'window', 'chooser', 'clock', 'util']
  cobol_objects += custom_target(name + '.o',
    input: name + '.cob',
    output: name + '.o',
    depend_files: copybooks + [version_cpy],
    command: [cobc, '-c', cobol_flags, '-o', '@OUTPUT@', '@INPUT@'],
  )
endforeach
cobol_objects += custom_target('lamplight.o',
  input: 'lamplight.cob',
  output: 'lamplight.o',
  depend_files: copybooks,
  command: [cobc, '-c', '-x', cobol_flags, '-o', '@OUTPUT@', '@INPUT@'],
)

resources = gnome.compile_resources('resources', 'lamplight.gresource.xml',
  c_name: 'lamplight',
)

lamplight = executable('lamplight',
  'shim.c', resources, cobol_objects,
  dependencies: [adw, gtk, gio_unix, cob],
  install: true,
)
