local windowsobservlib = import '../windows-observ-lib/main.libsonnet';
local g = import './g.libsonnet';
local config = (import './config.libsonnet')._config;
local activedirectorymixin =
  windowsobservlib.new()
  + windowsobservlib.withConfigMixin(config)
  + {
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

local activedirectorydashboards = ['activedirectory', 'logs'];

{
  grafanaDashboards+:: {
    [key]: activedirectorymixin.grafana.dashboards[key]
    for key in activedirectorydashboards
    if key in activedirectorymixin.grafana.dashboards
  },
  prometheusAlerts+:: activedirectorymixin.prometheus.alerts,
  prometheusRules+:: activedirectorymixin.prometheus.recordingRules,
}
