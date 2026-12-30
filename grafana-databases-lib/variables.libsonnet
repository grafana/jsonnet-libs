// V2 variable builders. Products choose the variables, their order and selectors.
local variable(kind, spec) = {
  kind: kind,
  spec: {
    current: { text: '', value: '' },
    options: [],
    multi: false,
    includeAll: false,
    hide: 'dontHide',
    skipUrlSync: false,
    allowCustomValue: true,
  } + spec,
};

local allSelection = {
  multi: true,
  includeAll: true,
  allValue: '.*',
  current: { text: ['All'], value: ['$__all'] },
};

{
  datasource(name='datasource', pluginId='prometheus', label='Data source'):: variable('DatasourceVariable', {
    name: name,
    label: label,
    pluginId: pluginId,
    refresh: 'onDashboardLoad',
    regex: '',
  }),

  // Match every label value initially and allow narrowing to multiple selections.
  labels(name, metric, label, datasource, allByDefault=false):: variable('QueryVariable', {
    name: name,
    refresh: 'onDashboardLoad',
    regex: '',
    sort: 'alphabeticalAsc',
    query: {
      kind: 'DataQuery',
      group: 'prometheus',
      version: 'v0',
      datasource: { name: datasource },
      spec: {
        query: 'label_values(%s, %s)' % [metric, label],
        refId: 'PrometheusVariableQueryEditor-VariableQuery',
      },
    },
  } + (if allByDefault then allSelection else {})),
}
