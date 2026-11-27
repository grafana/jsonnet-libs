local g = import './g.libsonnet';
local var = g.dashboard.variable;
local winlib = import 'windows-observ-lib/main.libsonnet';
local config = (import 'config.libsonnet')._config;

local windows = winlib.new() + winlib.withConfigMixin(config);
local mixin = windows.asMonitoringMixin();

local datasourceRegex = {
  loki: 'Loki|.+logs',
  prometheus: 'Prometheus|Cortex|Mimir|grafanacloud-.+-prom',
};

local withDatasourceRegex(dashboard) =
  dashboard {
    templating+: {
      list: [
        if v.type == 'datasource' && std.objectHas(datasourceRegex, v.query)
        then v + var.datasource.withRegex(datasourceRegex[v.query])
        else v
        for v in super.list
      ],
    },
  };

mixin {
  grafanaDashboards:: std.mapWithKey(function(_, d) withDatasourceRegex(d), mixin.grafanaDashboards),
}
