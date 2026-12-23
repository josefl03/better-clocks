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

items_sources = []
foreach name : ['widgets', 'utils', 'stopwatch-item', 'stopwatch-lap', 'timer-item']
  items_sources += configure_file(
    input: '../src/@0@.vala'.format(name),
    output: 'clocks-@0@.vala'.format(name),
    copy: true,
  )
endforeach

items_test = executable(
  'items-test',
  files('items.vala', '../src/config.vapi'), chronometer_vala, items_sources,
  include_directories: config_h_dir,
  # The app build reports the warnings, here unused parts of utils would add noise
  vala_args: ['--vapidir', meson.project_source_root() / 'src', '--disable-warnings'],
  c_args: clocks_c_args + clocks_vala_c_args,
  dependencies: clocks_dependencies,
)

test('items', items_test)
