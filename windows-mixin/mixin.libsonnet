local winlib = import 'windows-observ-lib/main.libsonnet';
local config = (import 'config.libsonnet')._config;

(winlib.new() + winlib.withConfigMixin(config)).asMonitoringMixin()
