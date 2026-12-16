local alerts = import './alerts.libsonnet';
local config = import './config.libsonnet';
local dashboards = import './dashboards.libsonnet';
local g = import './g.libsonnet';
local panels = import './panels.libsonnet';
local commonlib = import 'common-lib/common/main.libsonnet';

{
  new(): {

    local this = self,
    config: config,
    signals:
      {
        [sig]: commonlib.signals.unmarshallJsonMulti(
          this.config.signals[sig],
          type=this.config.metricsSource
        )
        for sig in std.objectFields(this.config.signals)
      },
    grafana: {
      annotations: (import './annotations.libsonnet').new(this),
      links: {
        local link = g.dashboard.link,
        backToFleet:
          link.link.new('Back to Windows fleet', '/d/' + this.grafana.dashboards.fleet.uid)
          + link.link.options.withKeepTime(true)
          + link.link.options.withIncludeVars(true),
        backToOverview:
          link.link.new('Back to Windows overview', '/d/' + this.grafana.dashboards.overview.uid)
          + link.link.options.withKeepTime(true)
          + link.link.options.withIncludeVars(true),
        otherDashboards:
          link.dashboards.new('All Windows dashboards', this.config.dashboardTags)
          + link.dashboards.options.withIncludeVars(true)
          + link.dashboards.options.withKeepTime(true)
          + link.dashboards.options.withAsDropdown(true),
      },

      panels: panels.new(this),
      dashboards: dashboards.new(this),
    },

    prometheus: {
      alerts: alerts.new(this),
      recordingRules: {},
    },

    asMonitoringMixin(): {
      grafanaDashboards+:: this.grafana.dashboards,
      prometheusAlerts+:: this.prometheus.alerts,
      prometheusRules+:: this.prometheus.recordingRules,
    },
  },
  withConfigMixin(config): {
    config+: config,
  },

}
