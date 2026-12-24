// Only values that differ from the lib defaults. See windows-observ-lib/config.libsonnet for the rest.
{
  _config+:: {
    prometheusDatasourceRegex: 'Prometheus|Cortex|Mimir|grafanacloud-.+-prom',
    lokiDatasourceRegex: 'Loki|.+logs',
  },
}
