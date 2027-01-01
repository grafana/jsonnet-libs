// Tests for the building blocks: panel elements, queries, rows, and the
// elements and layout of a dashboard assembled from rows.
local test = import 'github.com/jsonnet-libs/testonnet/main.libsonnet';
local dblib = import 'grafana-databases-lib/main.libsonnet';


local db = dblib.new();
local custom = db + dblib.withConfigMixin({
  local shared = self,
  datasource: '$metrics',
  overview+: {
    variables: [
      dblib.variables.datasource('metrics'),
      dblib.variables.labels('zone', 'build_info', 'region', shared.datasource, allByDefault=true),
      dblib.variables.datasource('private') { spec+: { skipUrlSync: true } },
    ],
    minInterval: '5s',
    defaults: { metrics: 'west' },
  },
});

local a = dblib.panel('a', 'timeseries', 'A', queries=[
  dblib.query('prometheus', '$datasource', { expr: 'up' }),
  dblib.query('prometheus', '$datasource', { expr: 'down' }),
]);
local b = dblib.panel('b', 'stat', 'B');
local rows = [
  dblib.row('First', [b]),
  dblib.row('Second', [dblib.panel('b', 'stat', 'B'), a]),
];

test.new(std.thisFile)
+ test.case.new(
  name='Panel element',
  test=test.expect.eq(
    actual=[a.kind, a.spec.vizConfig.kind, a.spec.vizConfig.group, a.spec.data.kind, a.spec.vizConfig.spec.fieldConfig.overrides],
    expected=['Panel', 'VizConfig', 'timeseries', 'QueryGroup', []],
  ),
)
+ test.case.new(
  name='Queries get refIds in order',
  test=test.expect.eq(
    actual=[[q.spec.refId, q.spec.query.kind, q.spec.query.group, q.spec.query.datasource.name] for q in a.spec.data.spec.queries],
    expected=[['A', 'DataQuery', 'prometheus', '$datasource'], ['B', 'DataQuery', 'prometheus', '$datasource']],
  ),
)
+ test.case.new(
  name='withViz merges into the visualization config',
  test=test.expect.eq(
    actual=(a + dblib.withViz({ fieldConfig+: { defaults+: { unit: 's' } } })).spec.vizConfig.spec.fieldConfig,
    expected={ defaults: { unit: 's' }, overrides: [] },
  ),
)
+ test.case.new(
  name='Row columns default to its panel count, up to 4',
  test=test.expect.eq(
    actual=[r.spec.layout.spec.maxColumnCount for r in rows] + [dblib.row('Wide', [a, a, a, a, a]).spec.layout.spec.maxColumnCount],
    expected=[1, 2, 4],
  ),
)
+ test.case.new(
  name='Identical panels share one element and ids follow first appearance',
  test=test.expect.eq(
    actual={ [name]: dblib.elements(rows)[name].spec.id for name in std.objectFields(dblib.elements(rows)) },
    expected={ b: 1, a: 2 },
  ),
)
+ test.case.new(
  name='Every layout reference has an element',
  test=test.expect.eq(
    actual=std.all([
      std.objectHas(dblib.elements(rows), item.spec.element.name)
      for row in dblib.layout(rows).spec.rows
      for item in row.spec.layout.spec.items
    ]),
    expected=true,
  ),
)
+ test.case.new(
  name='Changing a row panels changes its layout',
  test=test.expect.eq(
    actual=[i.spec.element.name for i in (dblib.row('Third', [a]) { panels:: [b, a] }).spec.layout.spec.items],
    expected=['b', 'a'],
  ),
)
+ test.case.new(
  name='Dashboard variables and queries use the configured datasource and defaults',
  test=(
    local spec = custom.overview.dashboard('test', 'Test', rows).spec;
    local zone = spec.variables[1].spec;
    test.expect.eq(
      actual=[
        zone.query.spec.query,
        zone.query.datasource.name,
        spec.variables[0].spec.current.value,
        custom.overview.query('Up', 'up').spec.query.datasource.name,
        spec.elements.a.spec.data.spec.queryOptions.interval,
        db.overview.dashboard('base', 'Base', rows).spec.variables,
      ],
      expected=['label_values(build_info, region)', '$metrics', 'west', '$metrics', '5s', []],
    )
  ),
)
+ test.case.new(
  name='Navigation forwards only URL variables and preserves explicit links',
  test=(
    local panel = custom.overview.navigation('links', [
      { title: 'Detail', uid: 'detail', variableNames: { metrics: 'prom' } },
      { title: 'Custom', url: './d/custom?${__all_variables}' },
    ]);
    test.expect.eq(
      actual=std.split(panel.spec.vizConfig.spec.options.content, '\n'),
      expected=[
        '- [Detail](/d/detail?from=${__from}&to=${__to}&var-prom=${metrics:percentencode}&${zone:queryparam})',
        '- [Custom](./d/custom?${__all_variables})',
      ],
    )
  ),
)
+ test.case.new(
  name='Status preserves custom failure thresholds in increasing order',
  test=test.expect.eq(
    actual=[s.value for s in db.overview.status([], 0.02, 0.1).spec.vizConfig.spec.fieldConfig.defaults.thresholds.steps],
    expected=[null, 0.02, 0.1],
  ),
)
+ test.case.new(
  name='Overview timeline spans the middle two columns',
  test=test.expect.eq(
    actual=[
      [item.spec.x, item.spec.width]
      for item in db.overview.row('Health', [a, b, dblib.panel('c', 'text', 'C')], [6, 12, 6]).spec.layout.spec.items
    ],
    expected=[[0, 6], [6, 12], [18, 6]],
  ),
)
+ test.case.new(
  name='HTTP status colors are keyed by legend even when some classes are absent',
  test=
  local overview = db.overview;
  local requests = overview.series('requests', 'Requests', 'reqps', [], stacked=true, overrides=overview.httpStatusColors);
  local fields = requests.spec.vizConfig.spec.fieldConfig;
  local colors = { [o.matcher.options]: o.properties[0].value.fixedColor for o in fields.overrides };
  test.expect.eq(
    actual=[fields.defaults.custom.fillOpacity, colors['2xx'], colors['3xx'], colors['4xx'], colors['5xx'], colors['error']],
    expected=[100, 'green', 'blue', 'orange', 'red', 'red'],
  ),
)
+ test.case.new(
  name='Fixed grids follow panel replacements in a row mixin',
  test=
  local row = db.overview.row('Details', [a, b], [12, 12]) { panels:: [b, a] };
  test.expect.eq(
    actual=[item.spec.element.name for item in row.spec.layout.spec.items],
    expected=['b', 'a'],
  ),
)
+ test.case.new(
  name='Traffic groups with the same display title keep distinct element IDs',
  test=
  local panels = db.overview.panels;
  local primary = panels.traffic('primary', 'Read', [], [], []);
  local replica = panels.traffic('replica', 'Read', [], [], []);
  local row = db.overview.row('Latency', [primary.latency, replica.latency], widths=[12, 12]);
  test.expect.eq(
    actual=std.objectFields(dblib.elements([row])),
    expected=['primary-latency', 'replica-latency'],
  ),
)
+ test.case.new(
  name='Minimum interval applies only to queries without an explicit interval',
  test=(
    local custom = a { name:: 'custom', spec+: { data+: { spec+: { queryOptions+: { interval: '1m' } } } } };
    local panels = dblib.elements([dblib.row('Test', [a, b, custom])], minInterval='1s');
    test.expect.eq(
      actual=[panels[key].spec.data.spec.queryOptions for key in ['a', 'b', 'custom']],
      expected=[{ interval: '1s' }, {}, { interval: '1m' }],
    )
  ),
)
+ test.case.new(
  name='Datasource labels can distinguish plugins without changing variable names',
  test=(
    local variables = [
      dblib.variables.datasource('prometheus_datasource', label='Prometheus data source'),
      dblib.variables.datasource('loki_datasource', 'loki', 'Loki data source'),
    ];
    test.expect.eq(
      actual=[[v.spec.name, v.spec.pluginId, v.spec.label] for v in variables],
      expected=[
        ['prometheus_datasource', 'prometheus', 'Prometheus data source'],
        ['loki_datasource', 'loki', 'Loki data source'],
      ],
    )
  ),
)
+ test.case.new(
  name='Overview traffic panels use the declared datasource and expose rates and durations',
  test=(
    local overview = dblib.new({ overview+: { variables: [dblib.variables.datasource()] } }).overview;
    local requests = overview.query('Requests', 'sum(rate(requests_total[5m]))');
    local latency = overview.query('Average', 'histogram_avg(sum(rate(request_duration_seconds[5m])))');
    local traffic = overview.panels.traffic('read', 'Read', [], [requests], [latency]);
    local row = overview.row('Reads', [traffic.requests, traffic.latency], widths=[12, 12]);
    local dashboard = overview.dashboard('overview', 'Overview', [row]);
    local datasource = dashboard.spec.variables[0].spec;
    local panels = [
      dashboard.spec.elements[item.spec.element.name].spec
      for item in dashboard.spec.layout.spec.rows[0].spec.layout.spec.items
    ];
    test.expect.eq(
      actual=[
        dashboard.metadata.name,
        dashboard.spec.title,
        std.get(datasource, 'label'),
        [panel.vizConfig.spec.fieldConfig.defaults.unit for panel in panels],
        [panel.data.spec.queries[0].spec.query.datasource.name for panel in panels],
      ],
      expected=['overview', 'Overview', 'Data source', ['reqps', 's'], ['$' + datasource.name, '$' + datasource.name]],
    )
  ),
)
+ test.case.new(
  name='Overview opens on the last hour with a shared crosshair',
  test=(
    local spec = db.overview.dashboard('overview', 'Overview', rows).spec;
    test.expect.eq(
      actual=[spec.timeSettings.from, spec.timeSettings.to, spec.cursorSync],
      expected=['now-1h', 'now', 'Crosshair'],
    )
  ),
)
+ test.case.new(
  name='Native latency aggregates histogram rates before computing quantiles and averages',
  test=(
    local latency = dblib.promql.latency('rate(request_duration_seconds[5m])');
    test.expect.eq(
      actual=[latency.percentile(0.5), latency.average],
      expected=[
        'histogram_quantile(0.5, sum(rate(request_duration_seconds[5m])))',
        'histogram_avg(sum(rate(request_duration_seconds[5m])))',
      ],
    )
  ),
)
+ test.case.new(
  name='Latency prefers native samples and falls back to classic for missing samples',
  test=(
    local classic = dblib.promql.classicLatency('buckets', 'total', 'requests');
    local latency = dblib.promql.latency('native_rate', fallback=classic);
    test.expect.eq(
      actual=[latency.percentile(0.5), latency.average],
      expected=[
        '(histogram_quantile(0.5, sum(native_rate))) or (histogram_quantile(0.5, sum by (le) (buckets)))',
        '(histogram_avg(sum(native_rate))) or (sum(total) / sum(requests))',
      ],
    )
  ),
)
+ test.case.new(
  name='Classic traffic latency stays in seconds from PromQL through the panel',
  test=(
    local rates = dblib.promql.classicLatency('bucket_rate', 'sum_rate', 'count_rate');
    local queries = [
      db.overview.query('Median', rates.percentile(0.5)),
      db.overview.query('Average', rates.average),
    ];
    local panel = db.overview.panels.traffic('read', 'Read', [], [], queries).latency.spec;
    test.expect.eq(
      actual=[
        panel.vizConfig.spec.fieldConfig.defaults.unit,
        [q.spec.query.spec.expr for q in panel.data.spec.queries],
      ],
      expected=['s', ['histogram_quantile(0.5, sum by (le) (bucket_rate))', 'sum(sum_rate) / sum(count_rate)']],
    )
  ),
)
+ test.case.new(
  name='Health preserves the supplied alert scope',
  test=(
    local panels = db.overview.panels;
    local selector = 'region="west"';
    local alerts = panels.health([], selector, [], alertName='Service').alerts.spec.vizConfig.spec.options;
    test.expect.eq(
      actual=[
        alerts.alertName,
        alerts.alertInstanceLabelFilter,
        'alertName' in panels.health([], selector, []).alerts.spec.vizConfig.spec.options,
      ],
      expected=['Service', selector, false],
    )
  ),
)
+ test.case.new(
  name='Only opted-in label variables start with all values selected',
  test=(
    local zone = custom.config.overview.variables[1].spec;
    local job = dblib.variables.labels('job', 'info', 'job', '$metrics').spec;
    test.expect.eq(
      actual=[
        [zone.multi, zone.includeAll, zone.allValue, zone.current],
        [job.multi, job.includeAll, 'allValue' in job, job.current.value],
      ],
      expected=[
        [true, true, '.*', { text: ['All'], value: ['$__all'] }],
        [false, false, false, ''],
      ],
    )
  ),
)
