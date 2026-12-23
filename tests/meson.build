# Meson cannot compile a Vala source that lives outside this directory
chronometer_vala = configure_file(
  input: '../src/chronometer.vala',
  output: 'clocks-chronometer.vala',
  copy: true,
)

chronometer_test = executable(
  'chronometer-test',
  files('chronometer.vala'), chronometer_vala,
  c_args: clocks_c_args + clocks_vala_c_args,
  dependencies: [ glib, gobject, clocks_c_dep ],
)

test('chronometer', chronometer_test)
