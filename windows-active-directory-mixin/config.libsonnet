{
  _config+:: {
    enableADDashboard: true,
    groupLabels: ['job'],
    uid: 'active-directory',
    dashboardTags: ['windows', 'active-directory'],
    prometheusDatasourceRegex: 'Prometheus|Cortex|Mimir|grafanacloud-.+-prom',
    lokiDatasourceRegex: 'Loki|.+logs',
    // The `query` template function is only supported by Prometheus/Mimir (datasource-managed) rule evaluation.
    // Set to false when alerts are installed as Grafana-managed rules, which do not support it.
    alertsQueryTemplateEnabled: true,
  },
}
