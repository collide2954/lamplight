# SPDX-License-Identifier: GPL-3.0-or-later
clock_test = custom_target('clock-test',
  input: ['clock-test.cob', '../src/clock.cob'],
  output: 'clock-test',
  command: [cobc, '-x', '-free', '-fstatic-call', '-o', '@OUTPUT@', '@INPUT@'],
  build_by_default: true,
)
test('clock', clock_test, suite: 'unit')

test('shim-has-no-logic', find_program('shim-has-no-logic.sh'), suite: 'unit',
  args: [meson.project_source_root() / 'src' / 'shim.c'])

test('dbus', find_program('python3'), suite: 'dbus',
  args: [files('test_dbus.py'), lamplight, meson.project_build_root() / 'data'],
  depends: [compiled_schemas],
  timeout: 120,
  is_parallel: false,
)

desktop_validate = find_program('desktop-file-validate', required: false)
if desktop_validate.found()
  test('desktop-file', desktop_validate, args: [desktop_file], suite: 'unit')
endif
appstreamcli = find_program('appstreamcli', required: false)
if appstreamcli.found()
  test('metainfo', appstreamcli, suite: 'unit',
    args: ['validate', '--no-net', '--explain', metainfo_source])
endif
