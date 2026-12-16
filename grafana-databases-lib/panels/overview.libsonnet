local colors = import '../colors.libsonnet';
local d = import '../dashboard.libsonnet';

// Panel groups are independent. A mixin can use just one group or extend it
// with product-specific panels before assembling its rows.
function(overview) {
  health(links, selector, queries, alertName=null):: {
    links: overview.navigation(
      'health-links',
      links,
      'Status shows error rates over time. Use these dashboards to investigate failures.',
    ),
    status: overview.status(queries) + d.withViz({
      fieldConfig+: {
        defaults+: {
          mappings: [{ type: 'value', options: { '-1': { text: 'No data', color: colors.noData } } }],
        },
      },
    }),
    alerts: overview.firingAlerts(selector, alertName),
  },

  // Use a stable key for the element IDs, independently of the display title.
  // The display unit must match the supplied expressions. No conversion is applied.
  traffic(key, title, links, requests, latency, latencyUnit='ms'):: {
    links: overview.navigation(
      key + '-links',
      links,
      'Explore %s traffic, latency and resource usage.' % std.asciiLower(title),
    ),
    requests: overview.series(
      key + '-requests',
      title=title + ' requests / sec',
      unit='reqps',
      queries=requests,
      stacked=true,
      overrides=overview.httpStatusColors,
    ),
    latency: overview.series(
      key + '-latency',
      title=title + ' latency',
      unit=latencyUnit,
      queries=latency,
    ),
  },

  rules(links, evaluations, latency, notifications):: {
    links: overview.navigation(
      'rules-links',
      links,
      'Check rule evaluation times, missed evaluations and alert delivery.',
    ),
    evaluations: overview.series(
      'evaluations',
      title='Rule evaluations / sec',
      unit='short',
      queries=evaluations,
      stacked=true,
      overrides=overview.outcomeColors,
    ),
    latency: overview.series(
      'evaluation-latency',
      title='Rule evaluation latency',
      unit='s',
      queries=latency,
    ),
    notifications: overview.series(
      'notifications',
      title='Alertmanager notifications / sec',
      unit='short',
      queries=notifications,
      stacked=true,
      overrides=overview.outcomeColors,
    ),
  },

  storage(links, requests, operations):: {
    links: overview.navigation(
      'storage-links',
      links,
      'Inspect object storage requests, failed operations and stored data.',
    ),
    requests: overview.series(
      'storage-requests',
      title='Requests / sec',
      unit='reqps',
      queries=requests,
      stacked=true,
      overrides=overview.outcomeColors,
    ),
    operations: overview.series(
      'operations',
      title='Operations / sec',
      unit='reqps',
      queries=operations,
      stacked=true,
      overrides=[
        overview.colorOverride('upload', colors.storage.upload),
        overview.colorOverride('download', colors.storage.download),
        overview.colorOverride('list', colors.storage.list),
        overview.colorOverride('delete', colors.storage.delete),
      ],
    ),
  },
}
