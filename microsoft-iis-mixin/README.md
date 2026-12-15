# Microsoft IIS mixin

Dashboards and alerts for Microsoft IIS, built on [common-lib signals](../common-lib/common/signal/README.md). The metrics come from the `iis` collector of windows_exporter.

## Dashboards

- **Microsoft IIS overview**: whether metrics are being collected, and requests, errors, traffic, connections and cache hit ratios for each server and site.
- **Microsoft IIS applications**: requests, HTTP.sys request queues, WebSocket connections, threads, worker processes and cache hit ratios for each application pool.
- **Microsoft IIS logs**: access logs for each site. Shown when `enableLokiLogs` is true.

IIS writes access logs to `C:\inetpub\logs\LogFiles\W3SVC<site ID>\u_ex<date>.log`, one folder for each site. The logs dashboard expects a `site` label on each log line.

![Screenshot1 of the overview dashboard](https://storage.googleapis.com/grafanalabs-integration-assets/iis/screenshots/overview-1.png)
![Screenshot2 of the overview dashboard](https://storage.googleapis.com/grafanalabs-integration-assets/iis/screenshots/overview-2.png)
![Screenshot3 of the overview dashboard](https://storage.googleapis.com/grafanalabs-integration-assets/iis/screenshots/overview-3.png)
![Screenshot1 of the applications dashboard](https://storage.googleapis.com/grafanalabs-integration-assets/iis/screenshots/application-1.png)
![Screenshot2 of the applications dashboard](https://storage.googleapis.com/grafanalabs-integration-assets/iis/screenshots/application-2.png)
![Screenshot3 of the applications dashboard](https://storage.googleapis.com/grafanalabs-integration-assets/iis/screenshots/application-3.png)

## Alerts

The rule group is named `<uid>-alerts`.

| Alert | Severity | Fires when |
|---|---|---|
| `MicrosoftIIS5xxRequestErrors` | warning / critical | The share of an application pool's responses with the status code 500 is above `alertsWarningHigh5xxErrorRate` / `alertsCriticalHigh5xxErrorRate`, and the pool sent more than 5 of them in 5m, for 5m. windows_exporter reports no other 5xx code. |
| `MicrosoftIISSuccessRateForWebsocket` | critical | The share of WebSocket connection attempts an application pool accepts is below `alertsCriticalLowWebsocketConnectionSuccessRate` for 5m. |
| `MicrosoftIISThreadpoolUtilization` | critical | Busy IIS native threads in an application pool are above `alertsCriticalHighThreadPoolUtilization` of the pool maximum for 5m. |
| `MicrosoftIISApplicationPoolDown` | critical | An application pool is not running while HTTP.sys rejects requests for it, for 5m. A pool stopped on purpose that gets no requests doesn't fire. |
| `MicrosoftIISHighQueueRejectionRate` | warning / critical | The share of requests to a running application pool that its HTTP.sys queue rejects is above `alertsWarningHighQueueRejectionRate` / `alertsCriticalHighQueueRejectionRate`, and the queue rejected more than 5 requests in 5m, for 5m. |
| `MicrosoftIISWorkerProcessFailures` | warning | More than `alertsWarningHighWorkerProcessFailures` worker processes of an application pool fail in 5m, for 5m. |

## Import as a library

```sh
jb install github.com/grafana/jsonnet-libs/microsoft-iis-mixin
```

```jsonnet
local lib = import 'microsoft-iis-mixin/main.libsonnet';

(lib.new()
 + lib.withConfigMixin({
   filteringSelector: 'job="integrations/iis"',
   enableLokiLogs: true,
 })).asMonitoringMixin()
```

## Configuration

| Key | Default | Description |
|---|---|---|
| `filteringSelector` | `''` | Static selector for all queries and alerts, i.e. `job="integrations/iis"`. |
| `groupLabels` | `['job']` | |
| `instanceLabels` | `['instance']` | |
| `uid` | `'microsoft-iis'` | Prefix for dashboard uids and the alert group name. |
| `dashboardNamePrefix` | `'Microsoft IIS'` | Prefix for dashboard titles. |
| `dashboardTags` | `[uid, uid + '-mixin']` | |
| `dashboardPeriod` | `'now-1h'` | Default time range of the dashboards. |
| `dashboardTimezone` | common-lib default | |
| `dashboardRefresh` | `'1m'` | |
| `metricsSource` | `['prometheus', 'prometheus_pre_0_32']` | See [Metrics sources](#metrics-sources). |
| `enableLokiLogs` | `true` | Logs dashboard and logs link. |
| `logsFilteringSelector` | `filteringSelector` | |
| `logsGroupLabels` | `groupLabels` | |
| `logsInstanceLabels` | `instanceLabels` | |
| `extraLogLabels` | `['site']` | Extra labels of the logs dashboard. |
| `logsVolumeGroupBy` | `'site'` | Label that groups the logs volume. |
| `showLogsVolume` | `true` | |
| `logsExtraFilters` | `''` | LogQL pipeline stages added to the logs query. |
| `customAllValue` | `'.*'` | Value of the All option in the logs variables. `'.+'` matches only series that carry the label. |
| `alertsWarningHigh5xxErrorRate` | `5` | % of responses. |
| `alertsCriticalHigh5xxErrorRate` | `10` | % of responses. |
| `alertsCriticalLowWebsocketConnectionSuccessRate` | `80` | % of connection attempts. |
| `alertsCriticalHighThreadPoolUtilization` | `90` | % of the pool maximum. |
| `alertsWarningHighWorkerProcessFailures` | `10` | Count of failures in 5m. |
| `alertsWarningHighQueueRejectionRate` | `5` | % of requests that arrive at the queue. |
| `alertsCriticalHighQueueRejectionRate` | `10` | % of requests that arrive at the queue. |

`alertsCriticalHigh5xxRequests`, a count of 500 responses, is replaced by `alertsWarningHigh5xxErrorRate` and `alertsCriticalHigh5xxErrorRate`, a percentage of responses. Setting it has no effect.

`alertsWarningHighRejectedAsyncIORequests` is removed with the `MicrosoftIISRejectedAsyncIORequests` alert. Setting it has no effect.

## Metrics sources

`metricsSource` sets which windows_exporter versions the queries read. The default lists both sources.

- `prometheus`: windows_exporter v0.32 and later.
- `prometheus_pre_0_32`: windows_exporter v0.31.x, such as the version Alloy v1.22 embeds.

Keep `prometheus_pre_0_32` while any server collects with v0.31.x.

## Generate dashboards and alerts

```sh
make
```
