# MongoDB mixin

Dashboards and alerts for MongoDB, built on [common-lib signals](../common-lib/common/signal/README.md). The metrics come from the [Percona MongoDB exporter](https://github.com/percona/mongodb_exporter), which Grafana Alloy embeds as `prometheus.exporter.mongodb`.

## Dashboards

- **MongoDB overview**: every node in the selected clusters, with counts of nodes up and down, connections, operations and replication lag.
- **MongoDB instance**: one or more nodes in detail, with operations, latency, connections, queued operations, cursors, asserts and page faults.
- **MongoDB replica set**: members, elections, replication lag, heartbeats and the oplog.
- **MongoDB cluster**: a sharded cluster, with shards, sharded databases and collections, chunks, indexes, the balancer and traffic per shard.
- **MongoDB logs**: shown when `enableLokiLogs` is true.

The cluster dashboard needs the metrics of a `mongos` node. The replica set dashboard needs the metrics of replica set members.

## Alerts

| Alert | Severity | Fires when |
|---|---|---|
| `MongodbDown` | critical | a node reports `mongodb_up` as 0 for 5m |
| `MongodbReplicaMemberUnhealthy` | critical | a node reports a replica set member as unhealthy for 5m |
| `MongodbReplicationLag` | critical | a secondary reports itself more than `alertsCriticalReplicationLag` seconds behind for 5m |
| `MongodbReplicationHeadroom` | critical | the oplog window of a replica set is shorter than the time its furthest-behind secondary is behind the primary for 5m |
| `MongodbNumberCursorsOpen` | warning | a node has more than `alertsWarningCursorsOpen` open cursors for 2m |
| `MongodbCursorsTimeouts` | warning | more than `alertsWarningCursorsTimeouts` cursors a minute time out on a node for 2m |
| `MongodbTooManyConnections` | warning | a node uses more than `alertsWarningConnectionUtilization` percent of its connections for 2m |
| `MongodbReadRequestsQueueingUp` | warning | the queue of read requests on a node keeps growing for 5m |
| `MongodbWriteRequestsQueueingUp` | warning | the queue of write requests on a node keeps growing for 5m |

## Import as a library

```sh
jb install github.com/grafana/jsonnet-libs/mongodb-mixin
```

This example selects one job and turns the logs dashboard off:

```jsonnet
local lib = import 'mongodb-mixin/main.libsonnet';

(lib.new()
 + lib.withConfigMixin({
   filteringSelector: 'job="integrations/mongodb"',
   enableLokiLogs: false,
 })).asMonitoringMixin()
```

## Configuration

| Key | Default | Description |
|---|---|---|
| `filteringSelector` | `''` | Static selector for all queries and alerts. |
| `groupLabels` | `['job', 'mongodb_cluster']` | Labels that identify a cluster. |
| `instanceLabels` | `['service_name', 'instance']` | Labels that identify a node. `service_name` is a name you give a node or a group of nodes. |
| `uid` | `'mongodb'` | Prefix for dashboard uids. |
| `dashboardNamePrefix` | `'MongoDB'` | Prefix for dashboard titles. |
| `dashboardTags` | `['mongodb']` | Tags on every dashboard. Earlier versions used `mongodb-mixin`, so update anything that finds these dashboards by that tag. |
| `dashboardPeriod` | `'now-1h'` | |
| `dashboardRefresh` | `'1m'` | |
| `dashboardTimezone` | `''` | Dashboard time zone. Empty uses the Grafana default. |
| `customAllValue` | `'.+'` | What the All option of a dashboard variable matches. `.+` leaves out series that do not have the label. The MongoDB cluster and Service name variables match `.*`, so they keep series without the label. |
| `metricsSource` | `['percona_mongodb']` | Metrics sources to build queries for. |
| `enableLokiLogs` | `true` | Logs dashboard and the links to it. |
| `extraLogLabels` | `['level']` | Labels shown as variables on the logs dashboard. |
| `logsFilteringSelector` | `filteringSelector` | Static selector for log queries. |
| `logsGroupLabels` | `groupLabels` | Labels that identify a cluster in logs. |
| `logsInstanceLabels` | `instanceLabels` | Labels that identify a node in logs. |
| `logsVolumeGroupBy` | `'level'` | Label the logs volume panel groups by. |
| `showLogsVolume` | `true` | Logs volume panel on the logs dashboard. |
| `logsExtraFilters` | `''` | LogQL pipeline stages added to the logs query. |
| `alertsCriticalReplicationLag` | `60` | seconds |
| `alertsWarningCursorsOpen` | `10000` | count |
| `alertsWarningCursorsTimeouts` | `100` | count per minute |
| `alertsWarningConnectionUtilization` | `80` | percent |

## Logs

For the logs dashboard to select the MongoDB logs in your logs data source, send them with the same `job`, `mongodb_cluster`, `service_name` and `instance` labels as the metrics.

## Generate dashboards and alerts

Install the tools:

```sh
go install github.com/jsonnet-bundler/jsonnet-bundler/cmd/jb@latest
go install github.com/monitoring-mixins/mixtool/cmd/mixtool@latest
go install github.com/google/go-jsonnet/cmd/jsonnetfmt@latest
```

Then generate the dashboards in `dashboards_out` and the alerts in `prometheus_rules_out`:

```sh
make
```

Import the files in `dashboards_out` into Grafana and `prometheus_rules_out/prometheus_alerts.yaml` into Prometheus.
