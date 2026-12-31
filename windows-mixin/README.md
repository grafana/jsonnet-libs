# Windows mixin

The Windows mixin is a set of configurable Grafana dashboards and alerts for hosts running windows_exporter.
It is built from the [windows-observ-lib](../windows-observ-lib/README.md).

## Dashboards

- Windows fleet overview
- Windows overview
- Windows CPU and system
- Windows disks and filesystems
- Windows logs

The Active Directory dashboard is off by default. Set `enableADDashboard` to `true` to add it.
The logs dashboard can be disabled with `enableLokiLogs: false`.

## Alerts

The alerts come from the lib:

- WindowsCPUHighUsage
- WindowsCPUSaturation
- WindowsMemoryHighUtilization
- WindowsDiskAlmostOutOfSpace
- WindowsDiskDriveNotHealthy
- WindowsDiskReadLatencyHigh
- WindowsDiskWriteLatencyHigh
- WindowsNetworkErrors
- WindowsNTPClientDelay
- WindowsNTPTimeOffset
- WindowsNodeHasRebooted
- WindowsServiceNotRunning
- WindowsServiceNotHealthy

The Active Directory alerts are added when `enableADDashboard` is `true`.

`make` leaves `prometheus_rules_out/` empty in this directory. The lib renders, lints and tests the alerts in `windows-observ-lib/prometheus_rules_out/`. To import them into Prometheus, render them with `mixtool generate alerts mixin.libsonnet -a prometheus_alerts.yaml`.

## Change the configuration

Edit `config.libsonnet`. It holds only the values that differ from the lib defaults.
All other options and their defaults are listed in the lib [config table](../windows-observ-lib/README.md).

```jsonnet
{
  _config+:: {
    filteringSelector: 'job="integrations/windows_exporter"',
    alertsCPUThresholdWarning: '80',
  },
}
```

Then run `make` to regenerate `dashboards_out`.
