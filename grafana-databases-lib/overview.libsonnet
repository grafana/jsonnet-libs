local colors = import './colors.libsonnet';
local d = import 'dashboard.libsonnet';
local g = import 'g.libsonnet';
local ts = g.panel.timeSeries;
local timeline = g.panel.stateTimeline;
local alerts = g.panel.alertList.options.UnifiedAlertListOptions;

function(config) {
  local options = config.overview,
  local defaults = std.get(options, 'defaults', {}),
  local variables = [
    if v.spec.name in defaults then
      local value = defaults[v.spec.name];
      v { spec+: { current: { text: value, value: value } } }
    else v
    for v in std.get(options, 'variables', [])
  ],

  // Forward multi-selects as repeated parameters and encode single values.
  local parameter(spec, names) =
    if std.get(spec, 'multi', false) then '${%s:queryparam}' % spec.name
    else 'var-%s=${%s:percentencode}' % [std.get(names, spec.name, spec.name), spec.name],
  local url(link) =
    if 'url' in link then link.url
    else '/d/%s?' % link.uid + std.join('&', ['from=${__from}', 'to=${__to}'] + [
      parameter(v.spec, std.get(link, 'variableNames', {}))
      for v in variables
      if !std.get(v.spec, 'skipUrlSync', false)
    ]),

  query(legend, expr):: d.query('prometheus', config.datasource, {
    expr: expr,
    legendFormat: legend,
    range: true,
  }),

  panels:: (import './panels/overview.libsonnet')(self),

  // Links carry dashboard variables and the time range to the detail view.
  navigation(name, links, intro='')::
    local heading = if intro == '' then '' else intro + '\n\n';
    d.panel(name, 'text', if intro == '' then 'Explore' else '')
    + d.withViz(g.panel.text.options.withContent(heading + std.join('\n', [
      '- [%s](%s)' % [link.title, url(link)]
      for link in links
    ]))),

  // Keep the health timeline aligned with the two middle columns of detail rows.
  row(title, panels, widths=[6, 6, 6, 6])::
    d.row(title, panels) {
      local row = self,
      assert std.length(row.panels) == std.length(widths) && std.sum(widths) == 24,
      spec+: {
        layout: {
          kind: 'GridLayout',
          spec: {
            items: [
              {
                kind: 'GridLayoutItem',
                spec: {
                  x: std.sum(widths[:i]),
                  y: 0,
                  width: widths[i],
                  height: 8,
                  element: { kind: 'ElementReference', name: row.panels[i].name },
                },
              }
              for i in std.range(0, std.length(row.panels) - 1)
            ],
          },
        },
      },
    },

  // Queries return failure fractions, not percentages.
  status(queries, warning=0.01, critical=0.05)::
    d.panel('status', 'state-timeline', 'Status', queries=queries)
    + d.withViz(
      timeline.options.withShowValue('never')
      + timeline.options.withMergeValues(false)
      + timeline.options.withRowHeight(0.9)
      + timeline.options.withAlignValue('center')
      + timeline.standardOptions.withMin(0)
      + timeline.standardOptions.color.withMode('thresholds')
      + timeline.standardOptions.thresholds.withMode('absolute')
      + timeline.standardOptions.thresholds.withSteps([
        { color: colors.success, value: null },
        { color: colors.warning, value: warning },
        { color: colors.failure, value: critical },
      ])
    ),

  firingAlerts(selector, alertName=null)::
    d.panel('alerts', 'alertlist', 'Firing alerts')
    + d.withViz(
      alerts.withAlertInstanceLabelFilter(selector)
      + (if alertName == null then {} else alerts.withAlertName(alertName))
      + alerts.withDashboardAlerts(false)
      + alerts.withMaxItems(100)
      + alerts.withSortOrder(3)
      + alerts.withStateFilter({ firing: true, pending: false, noData: false, normal: false, 'error': true })
    ),

  // Match the legend, so colors stay stable when some status classes are absent.
  colorOverride(name, color, displayName=null, matcher='byName'):: {
    matcher: { id: matcher, options: name },
    properties: (if displayName == null then [] else [{ id: 'displayName', value: displayName }]) + [
      { id: 'color', value: { mode: 'fixed', fixedColor: color } },
    ],
  },

  httpStatusColors:: [
    self.colorOverride('2xx', colors.success),
    self.colorOverride('3xx', colors.redirect),
    self.colorOverride('4xx', colors.clientError),
    self.colorOverride('5xx', colors.failure),
    self.colorOverride('error', colors.failure),
  ],

  outcomeColors:: [
    self.colorOverride('/^success(ful)?$/', colors.success, matcher='byRegexp'),
    self.colorOverride('failed', colors.failure),
  ],

  series(name, title, unit, queries, stacked=false, overrides=[])::
    d.panel(name, 'timeseries', title, queries=queries)
    + d.withViz(
      ts.standardOptions.withUnit(unit)
      + ts.standardOptions.withOverrides(overrides)
      + ts.standardOptions.withMin(0)
      + ts.options.legend.withShowLegend(true)
      + (if stacked then
           ts.fieldConfig.defaults.custom.withStacking({ mode: 'normal', group: 'A' })
           + ts.fieldConfig.defaults.custom.withFillOpacity(100)
           + ts.fieldConfig.defaults.custom.withLineWidth(0)
         else {})
    ),

  dashboard(uid, title, rows)::
    local dash = g.apps.dashboard.v2;
    dash.new(uid, title)
    + dash.spec.withElements(d.elements(rows, minInterval=std.get(options, 'minInterval')))
    + dash.spec.withLayout(d.layout(rows))
    + dash.spec.withVariables(variables)
    + dash.spec.withAnnotations([])
    + dash.spec.withLinks([])
    + dash.spec.withCursorSync('Crosshair')
    + dash.spec.withPreload(false)
    + dash.spec.withTimeSettings({
      from: 'now-1h',
      to: 'now',
      autoRefresh: '',
      autoRefreshIntervals: ['5m', '15m', '1h'],
      hideTimepicker: false,
      fiscalYearStartMonth: 0,
    }),
}
