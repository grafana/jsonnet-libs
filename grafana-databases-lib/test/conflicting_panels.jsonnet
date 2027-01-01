local dblib = import 'grafana-databases-lib/main.libsonnet';

dblib.elements([
  dblib.row('First', [dblib.panel('same', 'stat', 'A')]),
  dblib.row('Second', [dblib.panel('same', 'stat', 'B')]),
])
