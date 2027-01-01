# grafana-databases-lib

Shared dashboard panels and rows for the Mimir, Loki, Tempo and Pyroscope
mixins, built on `grafonnet-latest`. Each mixin assembles its own dashboards
from them, so the shared parts stay consistent and the component-specific parts
stay in the mixin.

Panels and rows are dashboard v2 (`dashboard.grafana.app/v2`) elements and
rows. Dashboards still built with
grafana-builder use them through `dblib.legacy`, which converts them to
classic panels; once a dashboard no longer needs `legacy`, it is a v2 dashboard.

## Usage

```jsonnet
local dblib = import 'github.com/grafana/jsonnet-libs/grafana-databases-lib/main.libsonnet';

local databases =
  dblib.new({ clusterLabel: 'cluster', namespaceLabel: 'namespace' })
  + dblib.autoscaling.withConfigMixin({
    components: {
      distributor: { title: 'Distributor', hpaName: 'keda-hpa-distributor', keda: false },
      querier: { title: 'Querier', hpaName: 'keda-hpa-querier.*' },
    },
  });

databases.autoscaling.rows.querier              // a named row (a v2 RowsLayoutRow)
databases.autoscaling.panels.querier.replicas   // a named panel (a v2 Panel element)
```

A v2 dashboard keeps its panels in `spec.elements`, keyed by name, and their
placement in `spec.layout`. Every library panel carries its element name (e.g.
`autoscaling-querier-replicas`) and every row its panels, so `dblib.elements`
and `dblib.layout` build both halves from a list of rows, including custom rows
of named panels (`dblib.row`):

```jsonnet
local rows = [
  databases.autoscaling.rows.querier,
  dblib.row('Ruler', [databases.autoscaling.panels.ruler.replicas]),
];

local dash = (import 'g.libsonnet').apps.dashboard.v2;
dash.new('my-dashboard', 'My dashboard')
+ dash.spec.withElements(dblib.elements(rows))
+ dash.spec.withLayout(dblib.layout(rows))
// + variables, timeSettings, ... see test/dashboard.jsonnet
```

Rows can reuse an identical panel. `dblib.elements` assigns IDs in first-seen
order and rejects different panel definitions with the same name.

Everything reads `config` through `self`, so a config mixin applies wherever it
is added, and overriding a named panel also changes it in its rows:

```jsonnet
databases
+ dblib.autoscaling.withPanelMixin(
  component='querier',
  panel='replicas',
  patch={ spec+: { title: 'Querier replicas' } },
)
```

In a mixin, build the instance in a hidden field from `$._config`, so that later
`_config+::` overrides still reach it.

## Config

Library-wide, through `dblib.new(config)` or `dblib.withConfigMixin`:

| Field                             | Default                          | Purpose                                      |
| --------------------------------- | -------------------------------- | -------------------------------------------- |
| `datasource`                      | `$datasource`                    | Prometheus datasource variable/uid           |
| `clusterLabel` / `namespaceLabel` | `cluster` / `namespace`          | Labels identifying a cluster and namespace   |
| `selector`                        | derived from the labels          | Matcher applied to kube-state-metrics series |
| `groupBy`                         | `[clusterLabel, namespaceLabel]` | Labels used to join series                   |

Each area keeps its own portion under `config.<area>`, set through
`dblib.<area>.withConfigMixin`.

## autoscaling

HPA/KEDA panels and rows, per component.

| Field          | Default                          | Purpose                                 |
| -------------- | -------------------------------- | --------------------------------------- |
| `hpaPrefix`    | `keda-hpa-`                      | Prefix KEDA gives the HPAs it creates   |
| `kedaNamespaceLabel` | `exported_namespace` | Label for the scaled object’s namespace on KEDA series |
| `kedaSelector` | `clusterLabel` + `kedaNamespaceLabel` | Matcher applied to KEDA series |
| `triggerLegend` | `{{ scaledObject }} {{ metric }}` | Legend of per-trigger series; `{{ scaler }}` suits named triggers |
| `axisMin`      | `null` (fit to data)             | Y-axis minimum, e.g. `0`                |
| `noValue`      | `Not auto-scaled`                | Shown instead of "No data" without an HPA; per-scaler panels say "Not scaled on \<scaler\>"; `null` keeps "No data" |
| `components`   | `{}`                             | Component key to its settings, below    |

Each component takes `hpaName` (required, a regex matched against
`horizontalpodautoscaler`), `title` (shown in the row title), `keda` (default
`true`; `false` leaves the KEDA-based panels out of the row), `scalers` (one
desired replicas panel per KEDA scaler, e.g. `{ cpu: { title: 'CPU' } }`) and
`extraReplicaQueries` (`{ expr, legend }` series added to the replicas panel).

Named panels per component: `replicas`, `desiredReplicas`,
`desiredReplicasByScaler.<scaler>` and `failures`. The constructors
(`replicasPanel`, `desiredReplicasPanel`, `failuresPanel`) are exposed too, for
panels a mixin needs to build differently.

## Overview panels

`databases.overview.panels` provides `health`, `traffic`, `rules` and `storage` groups.
Pass the mixin's queries and links to each group. Keep product-specific panels
alongside the shared panels in the same section.

```jsonnet
local databases = dblib.new({
  local shared = self,
  overview+: {
    variables: [
      dblib.variables.datasource(),
      dblib.variables.labels('job', 'service_build_info', 'job', shared.datasource),
    ],
  },
});
local panels = databases.overview.panels;
local reads = panels.traffic(
  key='read',
  title='Read',
  links=links.read,
  requests=queries.readRequests,
  latency=queries.readLatency,
) {
  queries: queryRatePanel,
};
```

Pass `allByDefault=true` to `dblib.variables.labels` to enable multiple
selections and start with **All** selected. Use a regex matcher (`=~`) for
that variable in PromQL so the initial `.*` matches every value.

The datasource dropdown defaults to `Data source`. To distinguish multiple
datasources, pass a label such as
`dblib.variables.datasource('loki_datasource', 'loki', label='Loki data source')`.

Build the dashboard with `databases.overview.dashboard(uid, title, rows)`.
It opens on the last hour with a shared crosshair across panels.
Set `config.overview.defaults` to a map of variable names to initial values
and `config.overview.minInterval` to a minimum interval for query panels.
Links with a `uid` forward the time range and URL-synced variables. Use
`variableNames` to rename single-value parameters or supply a complete `url`.

`databases.overview.query(legend, expr)` uses the configured datasource.
For native histograms, pass a raw or recorded histogram rate to
`dblib.promql.latency`. For classic histograms, pass the bucket, sum and
count rates to `dblib.promql.classicLatency`. Both return percentiles and averages
in seconds. Grafana scales the displayed unit.

When both formats are possible, supply a classic fallback. At each time step
PromQL prefers the native result and uses the classic result only when the
native sample is absent. Both expressions are evaluated. This selects between
aggregates, so it does not combine traffic from different histogram formats.

```jsonnet
local rate(suffix) = 'rate(request_duration_seconds%s{job="api"}[$__rate_interval])' % suffix;
local latency = dblib.promql.latency(
  rate(''),
  fallback=dblib.promql.classicLatency(rate('_bucket'), rate('_sum'), rate('_count')),
);
local queries = [
  databases.overview.query('99th percentile', latency.percentile(0.99)),
  databases.overview.query('Average', latency.average),
];
```

Use `dblib.promql.requestsByStatus` and `dblib.promql.outcomes` for request
and outcome rates.

Use a distinct traffic key for each path. For example, `reads.latency` and
`writes.latency` can share a field name because their Grafana element IDs
are `read-latency` and `write-latency`. Each dashboard has its own element
namespace. Use one health, rules and storage group per dashboard.

## Migrating grafana-builder dashboards

`dblib.legacy` lets dashboards still built with grafana-builder use the
library while they are moved to v2. It converts the v2 panels to the classic
panels grafana-builder rows hold, which lay them out by `span`:

```jsonnet
grafanaBuilderRow.addPanel(dblib.legacy.panel(databases.autoscaling.panels.querier.replicas))

std.foldl(function(row, p) row.addPanel(p),
          dblib.legacy.rowPanels(databases.autoscaling.rows.querier),
          grafana.row('Querier - autoscaling'))
```

`dblib.legacy.row` does the same fold and takes the title from the library row
(`Querier - autoscaling`), so every dashboard shows the same title. It takes the
function that builds the empty row, such as grafana-builder's `row` or a mixin's
override of it:

```jsonnet
dblib.legacy.row(databases.autoscaling.rows.querier, grafana.row)
```

## Test

```sh
cd test && make tests
```

`test/` holds testonnet suites for the autoscaling area (`test_autoscaling.libsonnet`),
the building blocks (`test_dashboard.libsonnet`) and the grafana-builder helpers
(`test_legacy.libsonnet`), and an example dashboard (`dashboard.jsonnet`)
built from whole library rows and a custom row of named panels. The root
`make tests` target runs them too.
