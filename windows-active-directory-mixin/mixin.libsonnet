local windowsobservlib = import '../windows-observ-lib/main.libsonnet';
local g = import './g.libsonnet';
local var = g.dashboard.variable;
local config = (import './config.libsonnet')._config;
local activedirectorymixin =
  windowsobservlib.new()

  {
    config+: config,
  }

  {
    grafana+: {
      local link = g.dashboard.link,
      links: {
        otherDashboards:
          link.dashboards.new('All Windows Active Directory dashboards', activedirectorymixin.config.dashboardTags)
          + link.dashboards.options.withIncludeVars(true)
          + link.dashboards.options.withKeepTime(true)
          + link.dashboards.options.withAsDropdown(true),
      },
    },
  };

local datasourceRegexes = {
  loki_datasource: 'Loki|.+logs',
  prometheus_datasource: 'Prometheus|Cortex|Mimir|grafanacloud-.+-prom',
};

local withDatasourceRegexes(dashboard) =
  dashboard {
    templating+: {
      list: [
        if std.objectHas(datasourceRegexes, v.name) then v + var.datasource.withRegex(datasourceRegexes[v.name]) else v
        for v in super.list
      ],
    },
  };

local activedirectorydashboards = ['activedirectory', 'logs'];
local selectedDashboards = {
  [key]: withDatasourceRegexes(activedirectorymixin.grafana.dashboards[key])
  for key in activedirectorydashboards
  if key in activedirectorymixin.grafana.dashboards
};

{
  grafanaDashboards+:: selectedDashboards,
  prometheusAlerts+:: activedirectorymixin.prometheus.alerts,
  prometheusRules+:: activedirectorymixin.prometheus.recordingRules,
}
