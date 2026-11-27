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
local g = import './g.libsonnet';
local var = g.dashboard.variable;
local winlib = import 'github.com/grafana/jsonnet-libs/windows-observ-lib/main.libsonnet';
local config = (import 'config.libsonnet')._config;
{
  local windows =
    winlib.new(
      dashboardNamePrefix=config.dashboardNamePrefix,
      uid=config.uid,
      filteringSelector=config.filteringSelector,
    )
    +
    {
      config+: config,
    },
  
  // get alerts from package:
  prometheusAlerts+:: windows.alerts,
  
  // get dashboards from package, buy modify datasource regex filters first using grafonnet:
  grafanaDashboards+::
    (windows {
       variables+: {
         datasources+: {
           loki+: var.datasource.withRegex('Loki|.+logs'),
           prometheus+: var.datasource.withRegex('Prometheus|Cortex|Mimir|grafanacloud-.+-prom'),
         },
       },
     })
    .dashboards,
}

// config.libsonnet file

{
  _config+:: {
    // labels to group windows hosts:
    groupLabels: ['job'],
    // labels to identify single windows host:
    instanceLabels: ['instance'],
    // selector to include in all queries(including alerts)
    filteringSelector: 'job=~".*windows.*"',
    // prefix all dashboards uids and alert groups
    uid: 'windows',
    // prefix dashboards titles
    dashboardNamePrefix: '',
    metricsSource: ['prometheus', 'prometheus_pre_0_32', 'prometheus_pre_0_31', 'prometheus_pre_0_30'],
    dashboardTags: ['windows'],
    dashboardPeriod: 'now-1h',
    dashboardTimezone: '',
    dashboardRefresh: '1m',

    alertsCPUThresholdWarning: '90',
    alertsCPUSaturationThresholdWarning: '2',  // threads waiting per logical processor
    alertMemoryUsageThresholdCritical: '90',
    alertDiskUsageThresholdCritical: '90',
    alertsDiskLatencyThresholdWarning: '0.05',  // seconds per read or write operation
    alertsNetworkErrorsThresholdWarning: '1',  // percent of all packets sent and received
    alertsServiceSelector: '',  // extra matchers for WindowsServiceNotRunning only, i.e. service!~"sppsvc|gupdate"
    // set to false to disable logs dashboard and logs annotations
    enableLokiLogs: true,
    extraLogLabels: ['channel', 'source', 'keywords', 'level'],
    logsVolumeGroupBy: 'level',
    showLogsVolume: true,
    logsExtraFilters:
    |||
        | label_format timestamp="{{__timestamp__}}"
        | drop channel_extracted,source_extracted,computer_extracted,level_extracted,keywords_extracted
        | line_format `{{ if eq "[[instance]]" ".*" }}{{ alignLeft 25 .instance}}|{{end}}{{alignLeft 12 .channel }}| {{ alignLeft 25 .source}}| {{ .message }}`
    |||,
  },
}


```
Examples:
Fleet dashboard:
![image](https://github.com/grafana/jsonnet-libs/assets/14870891/b36b6245-643a-426f-9745-5437d93815ad)
Overview dashboard:
![image](https://github.com/grafana/jsonnet-libs/assets/14870891/723df88c-a789-4e73-a85e-724d9ea06cd2)
Logs dashboard:
![image](https://github.com/grafana/jsonnet-libs/assets/14870891/ec136706-96c1-4bc4-b608-f7184327d845)
Drill down disks dashboard:
![image](https://github.com/grafana/jsonnet-libs/assets/14870891/dfcda70d-4c2e-494f-b092-7d37a13d65d1)


## Metrics sources

`metricsSource` selects the windows_exporter metric schemas that the queries cover. Listing several sources joins their queries with `or`, so a fleet on mixed exporter versions works during an upgrade.

| Source | windows_exporter versions |
|---|---|
| `prometheus` | v0.32.0 and later |
| `prometheus_pre_0_32` | v0.31.x |
| `prometheus_pre_0_31` | v0.30.x |
| `prometheus_pre_0_30` | before v0.30.0 |

The default lists all four.

`WindowsServiceNotRunning` needs windows_exporter v0.32.0 or later, which adds the `trigger_start` label. The rule renders only when `metricsSource` includes `prometheus`.

Set `alertsServiceSelector` to add matchers to all three service selectors of this rule, i.e. `service!~"sppsvc|gupdate"`. It does not affect panels or other alerts.

## Collectors used:

Grafana Agent/Alloy or combination of windows_exporter/promtail can be used in order to collect data required.

The following collectors should be enabled in windows_exporter/windows integration:

`enabled_collectors: cpu,logical_disk,net,os,service,system,textfile,time,diskdrive,pagefile,memory`

### Logs collection

Loki logs are used to populate logs dashboard and also for quering annotations.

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
