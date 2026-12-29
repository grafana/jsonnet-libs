# Windows observ lib

This observ lib can be used to generate observ package for Windows.

## Import

```sh
jb init
jb install https://github.com/grafana/jsonnet-libs/windows-observ-lib
```

## Examples

### Basic example

You can use lib to fill in monitoring-mixin structure:

```jsonnet
// mixin.libsonnet file
local winlib = import 'github.com/grafana/jsonnet-libs/windows-observ-lib/main.libsonnet';
local config = {
  // labels to group windows hosts
  groupLabels: ['job'],
  // labels to identify single windows host
  instanceLabels: ['instance'],
  // selector to include in all queries (including alerts)
  filteringSelector: 'job=~".*windows.*"',
  // prefix all dashboards uids and alert groups
  uid: 'windows',
  // prefix dashboards titles
  dashboardNamePrefix: '',
  // set to false to disable logs dashboard and logs annotations
  enableLokiLogs: true,
  // restrict the datasource variables
  prometheusDatasourceRegex: 'Prometheus|Cortex|Mimir|grafanacloud-.+-prom',
  lokiDatasourceRegex: 'Loki|.+logs',
};

local windows = winlib.new() + winlib.withConfigMixin(config);

// grafanaDashboards, prometheusAlerts and prometheusRules
windows.asMonitoringMixin()
```

`new()` returns the lib object.
`withConfigMixin()` overrides the defaults from the table below.
`asMonitoringMixin()` returns the standard `grafanaDashboards`, `prometheusAlerts` and `prometheusRules` fields.
The dashboards and alerts are also available as `windows.grafana.dashboards` and `windows.prometheus.alerts`.

Examples:
Fleet dashboard:
![image](https://github.com/grafana/jsonnet-libs/assets/14870891/b36b6245-643a-426f-9745-5437d93815ad)
Overview dashboard:
![image](https://github.com/grafana/jsonnet-libs/assets/14870891/723df88c-a789-4e73-a85e-724d9ea06cd2)
Logs dashboard:
![image](https://github.com/grafana/jsonnet-libs/assets/14870891/ec136706-96c1-4bc4-b608-f7184327d845)
Drill down disks dashboard:
![image](https://github.com/grafana/jsonnet-libs/assets/14870891/dfcda70d-4c2e-494f-b092-7d37a13d65d1)

## Configuration

All keys are optional. Thresholds are strings, because they are rendered into the alert expressions.

| Key | Default | Description |
|---|---|---|
| `groupLabels` | `['job']` | Labels that identify a group of hosts. |
| `instanceLabels` | `['instance']` | Labels that identify a single host. |
| `filteringSelector` | `''` | Static selector applied to all queries and alerts, i.e. `job="windows"`. |
| `dashboardTags` | `['windows']` | Tags of all dashboards. |
| `uid` | `'windows'` | Prefix of all dashboard uids and of the alert group name. |
| `dashboardNamePrefix` | `''` | Prefix of all dashboard titles. |
| `metricsSource` | every source in Metrics sources | Array of exporter metric schemas to cover. A string is rejected. See Metrics sources. |
| `ignoreVolumes` | `'HarddiskVolume.*'` | Regex of volumes excluded from the disk alerts. |
| `alertsCPUThresholdWarning` | `'90'` | CPU usage percent. |
| `alertsCPUSaturationThresholdWarning` | `'2'` | Threads waiting per logical processor. |
| `alertMemoryUsageThresholdCritical` | `'90'` | Memory usage percent. |
| `alertDiskUsageThresholdCritical` | `'90'` | Disk usage percent. |
| `alertsDiskLatencyThresholdWarning` | `'0.05'` | Seconds per read or write operation. |
| `alertsNetworkErrorsThresholdWarning` | `'1'` | Percent of all packets sent and received. |
| `alertsNTPClientDelayThresholdWarning` | `'1'` | Seconds of NTP round-trip delay. |
| `alertsNTPTimeOffsetThresholdWarning` | `'1'` | Seconds of NTP time offset. |
| `alertsNodeRebootedUptimeThresholdInfo` | `'600'` | Seconds. A node with less uptime counts as rebooted. |
| `alertsServiceSelector` | `''` | Extra matchers for `WindowsServiceNotRunning` only, i.e. `service!~"sppsvc\|gupdate"`. |
| `alertsQueryTemplateEnabled` | `true` | Use the `query` template function in alert descriptions. Set to `false` for Grafana-managed rules. |
| `dashboardPeriod` | `'now-1h'` | Default time range of the dashboards. |
| `dashboardTimezone` | `''` | Dashboard timezone. Empty uses the common-lib default. |
| `dashboardRefresh` | `'1m'` | Dashboard refresh interval. |
| `prometheusDatasourceRegex` | `''` | Regex that filters the Prometheus datasource variable. Empty lists all. |
| `lokiDatasourceRegex` | `''` | Regex that filters the Loki datasource variable. Empty lists all. |
| `enableADDashboard` | `false` | Add the Active Directory dashboard. Needs the `ad` collector. |
| `alertsHighPendingReplicationOperations` | `'50'` | Count of pending replication operations. |
| `alertsHighReplicationSyncRequestFailures` | `'0'` | Count of replication sync request failures. |
| `alertsHighPasswordChanges` | `'25'` | Count of password changes. |
| `alertsMetricsDownJobName` | `'integrations/windows_exporter'` | Job matched by `WinADMetricsDown` when `filteringSelector` has no `job=` or `job=~` matcher. |
| `enableLokiLogs` | `true` | Add the logs dashboard and logs annotations. |
| `extraLogLabels` | `['channel', 'source', 'keywords', 'level']` | Extra labels of the logs dashboard. |
| `logsVolumeGroupBy` | `'level'` | Label that groups the logs volume. |
| `logsGroupLabels` | `groupLabels` | Group labels of the logs. |
| `logsInstanceLabels` | `instanceLabels` | Instance labels of the logs. |
| `logsFilteringSelector` | `filteringSelector` | Selector applied to the logs queries. |
| `customAllValue` | `'.*'` | Value of the All option in the logs variables. `'.+'` matches only series that carry the label. |
| `showLogsVolume` | `true` | Show the logs volume panel. |
| `logsExtraFilters` | see `config.libsonnet` | LogQL pipeline stages added to the logs query. |

## Alerts

The rule group is named `windows-alerts-<uid>`. The `WinAD*` alerts render only with `enableADDashboard: true`. `WindowsServiceNotHealthy` renders only when `metricsSource` includes `prometheus_pre_0_30`.

| Alert | Severity | Description |
|---|---|---|
| `WindowsCPUHighUsage` | warning | CPU usage is above the threshold. |
| `WindowsCPUSaturation` | warning | Threads wait for CPU time above the per-core threshold. |
| `WindowsMemoryHighUtilization` | critical | Memory usage is above the threshold. |
| `WindowsDiskAlmostOutOfSpace` | critical | Disk usage is above the threshold. |
| `WindowsDiskDriveNotHealthy` | critical | A physical disk reports a state other than healthy. |
| `WindowsDiskReadLatencyHigh` | warning | Disk read latency is above the threshold. |
| `WindowsDiskWriteLatencyHigh` | warning | Disk write latency is above the threshold. |
| `WindowsNetworkErrors` | warning | Network packet errors are above the threshold. |
| `WindowsNTPClientDelay` | warning | NTP round-trip delay is above the threshold. |
| `WindowsNTPTimeOffset` | warning | NTP time offset is above the threshold. |
| `WindowsNodeHasRebooted` | info | Uptime is below the reboot threshold. |
| `WindowsServiceNotRunning` | warning | An automatic service is not running. |
| `WindowsServiceNotHealthy` | critical | A service is in a state other than ok. |
| `WinADHighPendingReplicationOperations` | warning | Pending Active Directory replication operations are above the threshold. |
| `WinADHighReplicationSyncRequestFailures` | critical | Replication sync request failures are above the threshold. |
| `WinADHighPasswordChanges` | warning | Password changes are above the threshold. |
| `WinADMetricsDown` | critical | The Active Directory metrics are missing. |

The runbook links point to the upstream windows_exporter runbooks. Their thresholds and wording can differ from the thresholds configured here.

## Metrics sources

`metricsSource` selects the windows_exporter metric schemas that the queries cover. Listing several sources joins their queries with `or`, so a fleet on mixed exporter versions works during an upgrade.

| Source | windows_exporter versions |
|---|---|
| `prometheus` | v0.32.0 and later |
| `prometheus_pre_0_32` | v0.31.x |
| `prometheus_pre_0_31` | v0.30.x |
| `prometheus_pre_0_30` | before v0.30.0 |

The default lists every source.

`WindowsServiceNotRunning` needs windows_exporter v0.32.0 or later, which adds the `trigger_start` label. The rule renders only when `metricsSource` includes `prometheus`.

Set `alertsServiceSelector` to add matchers to every service selector of this rule, i.e. `service!~"sppsvc|gupdate"`. It does not affect panels or other alerts.

## Collectors used:

Grafana Agent/Alloy, or windows_exporter with promtail, can collect the data required.

The following collectors should be enabled in windows_exporter/windows integration:

`enabled_collectors: cpu,logical_disk,net,os,service,system,textfile,time,diskdrive,pagefile,memory,ad`

The `ad` collector is needed only for the Active Directory dashboard and alerts (`enableADDashboard: true`).

### Logs collection

Loki logs are used to populate logs dashboard and also for querying annotations.

To opt-out, you can set `enableLokiLogs: false` in config. See example above.

The following scrape snippet can be used:

```yaml
    - job_name: integrations/windows-exporter-application
        windows_events:
        use_incoming_timestamp: true
        bookmark_path: "C:\\Program Files\\Grafana Agent\\bookmarks-app.xml"
        eventlog_name: "Application"
        labels:
            job: integrations/windows_exporter
            instance: 'win-test' # must match instance used in windows_exporter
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
    # disable or enable depending on your requirements
    - job_name: integrations/windows-exporter-security
        windows_events:
        use_incoming_timestamp: true
        bookmark_path: "C:\\Program Files\\Grafana Agent\\secsys.xml"
        eventlog_name: Security
        labels:
            job: integrations/windows_exporter
            instance: 'win-test' # must match instance used in windows_exporter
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
        bookmark_path: "C:\\Program Files\\Grafana Agent\\bookmarks-sys.xml"
        eventlog_name: "System"
        labels:
            job: integrations/windows_exporter
            instance: 'win-test' # must match instance used in windows_exporter
        relabel_configs:
        - source_labels: ['computer']
            target_label: 'agent_hostname'
        pipeline_stages:
        - json:
            expressions:
                source: source
                level: levelText
                keywords:
        - labels:
            source:
            level:
            keywords:
```
