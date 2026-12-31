# Windows Active Directory mixin
The Windows Active Directory mixin is a set of configurable Grafana dashboards and alerts.

The Windows Active Directory mixin contains the following dashboards:

- Windows Active Directory overview
- Windows logs

and the following Active Directory alerts, in addition to the Windows host alerts listed in [Alerts overview](#alerts-overview):

- WinADHighPendingReplicationOperations
- WinADHighReplicationSyncRequestFailures
- WinADHighPasswordChanges
- WinADMetricsDown

## Windows Active Directory overview
The Windows Active Directory overview dashboard provides details on alerts, LDAP operations and requests, bind operations, replication traffic, and database operations.
![Windows Active Directory overview dashboard (LDAP)](https://storage.googleapis.com/grafanalabs-integration-assets/windows-active-directory/screenshots/windows_active_directory_overview_1.png)
![Windows Active Directory overview dashboard (database)](https://storage.googleapis.com/grafanalabs-integration-assets/windows-active-directory/screenshots/window_active_directory_overview_2.png)

# Windows logs
The Windows logs dashboard provides details on incoming Windows application, security, and system logs.
![Windows logs dashboard](https://storage.googleapis.com/grafanalabs-integration-assets/windows-active-directory/screenshots/windows_active_directory_logs.png)

The mixin is built with the [windows-observ-lib](../windows-observ-lib/README.md). Import the lib and apply your config with `new()` and `withConfigMixin()`:

```jsonnet
local winlib = import 'windows-observ-lib/main.libsonnet';
local config = (import 'config.libsonnet')._config;

(winlib.new() + winlib.withConfigMixin(config)).asMonitoringMixin()
```

Windows logs are enabled by default and can be disabled by setting `enableLokiLogs` to `false` in `config.libsonnet`. Then run `make` again to regenerate the dashboards:

```jsonnet
{
  _config+:: {
    enableLokiLogs: false,
  },
}
```

For the selectors to properly work with the Windows logs ingested into your logs datasource, please also include the matching `instance` and `job` labels in the [scrape configs](https://grafana.com/docs/loki/latest/clients/promtail/configuration/#scrape_configs) to match the labels for ingested metrics.

```yaml
    - job_name: integrations/windows-exporter-application
      windows_events:
        use_incoming_timestamp: true
        eventlog_name: 'Application'
        bookmark_path: "./bookmarks-app.xml"
        xpath_query: '*'
        locale: 1033
        labels:
           job: integrations/windows_exporter
           instance: '<your-instance-name>' # must match instance used in windows_exporter
      relabel_configs:
        - source_labels: ['computer']
          target_label: 'agent_hostname'
      pipeline_stages:
        - json:
            expressions:
              source: source
              level: levelText
        - labels:
            source:
            level:
    - job_name: integrations/windows-exporter-system
      windows_events:
        use_incoming_timestamp: true
        bookmark_path: "./bookmarks-sys.xml"
        eventlog_name: "System"
        xpath_query: '*'
        locale: 1033
        # - 1033 to force English language
        # -  0 to use default Windows locale
        labels:
          job: integrations/windows_exporter
          instance: '<your-instance-name>' # must match instance used in windows_exporter
      relabel_configs:
        - source_labels: ['computer']
          target_label: 'agent_hostname'
      pipeline_stages:
        - json:
            expressions:
              source: source
              level: levelText
        - labels:
            source:
            level:
    - job_name: integrations/windows-exporter-security
      windows_events:
        use_incoming_timestamp: true
        bookmark_path: "./bookmarks-sys.xml"
        eventlog_name: "Security"
        xpath_query: '*'
        locale: 1033
        # - 1033 to force English language
        # -  0 to use default Windows locale
        labels:
          job: integrations/windows_exporter
          instance: '<your-instance-name>' # must match instance used in windows_exporter
      relabel_configs:
        - source_labels: ['computer']
          target_label: 'agent_hostname'
      pipeline_stages:
        - json:
            expressions:
              source: source
              level: levelText
        - labels:
            source:
            level:

```

## Alerts overview
- WinADHighPendingReplicationOperations: There is a high number of pending replication operations in Active Directory. A high number sustained over a period of time can indicate a problem with replication.
- WinADHighReplicationSyncRequestFailures: There are a number of replication synchronization request failures. These can cause authentication failures, outdated information being propagated across domain controllers, and potentially data loss or inconsistencies.
- WinADHighPasswordChanges: There is a high number of password changes. This may indicate unauthorised changes or attacks.
- WinADMetricsDown: Windows Active Directory metrics are down.
- WindowsCPUHighUsage: CPU usage is high.
- WindowsCPUSaturation: Threads are waiting for a logical processor.
- WindowsMemoryHighUtilization: Memory usage is high.
- WindowsDiskAlmostOutOfSpace: A disk volume is almost out of space.
- WindowsDiskDriveNotHealthy: A disk drive reports an unhealthy status.
- WindowsDiskReadLatencyHigh: Disk read latency is high.
- WindowsDiskWriteLatencyHigh: Disk write latency is high.
- WindowsNetworkErrors: The network interface reports packet errors.
- WindowsNTPClientDelay: The NTP client delay is high.
- WindowsNTPTimeOffset: The NTP time offset is high.
- WindowsNodeHasRebooted: The node has rebooted recently.
- WindowsServiceNotRunning: A monitored service is not running.
- WindowsServiceNotHealthy: A monitored service is not healthy.

Default thresholds can be changed in `config.libsonnet`. Threshold values are strings.

```jsonnet
{
  _config+:: {
    // alerts thresholds
    alertsHighPendingReplicationOperations: '50',  // count
    alertsHighReplicationSyncRequestFailures: '0',  // count
    alertsHighPasswordChanges: '25',  // count
    // used unless filteringSelector has a job= or job=~ matcher
    alertsMetricsDownJobName: 'integrations/windows_exporter',
  },
}
```

Some alert descriptions use the `query` template function, which is only supported by Prometheus/Mimir (datasource-managed) rule evaluation. When installing the alerts as Grafana-managed rules, set `alertsQueryTemplateEnabled` to `false` in `config.libsonnet` to omit these lines:

```jsonnet
{
  _config+:: {
    alertsQueryTemplateEnabled: false,
  },
}
```

## Install tools
```bash
go install github.com/jsonnet-bundler/jsonnet-bundler/cmd/jb@latest
go install github.com/monitoring-mixins/mixtool/cmd/mixtool@latest
```

For linting and formatting, you would also need `jsonnetfmt` installed. If you
have a working Go development environment, it's easiest to run the following:

```bash
go install github.com/google/go-jsonnet/cmd/jsonnetfmt@latest
```

The files in `dashboards_out` need to be imported
into your Grafana server. The exact details will be depending on your environment.

`make` leaves `prometheus_rules_out/` empty in this directory, because the alerts come from the lib. To import them into Prometheus, render them with `mixtool generate alerts mixin.libsonnet -a prometheus_alerts.yaml`.

## Generate dashboards and alerts
Edit `config.libsonnet` if required and then build JSON dashboard files for Grafana:

```bash
make
```

For more advanced uses of mixins, see
https://github.com/monitoring-mixins/docs.
