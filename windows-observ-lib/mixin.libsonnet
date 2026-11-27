local windowslib = import './main.libsonnet';

// Reference render that CI lints and tests.
local windows =
  windowslib.new()
  + windowslib.withConfigMixin({
    enableADDashboard: true,
    alertsServiceSelector: 'service!~"sppsvc|gupdate|edgeupdate"',
  });

windows.asMonitoringMixin()
