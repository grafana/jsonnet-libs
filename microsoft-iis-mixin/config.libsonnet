local commonlib = import 'common-lib/common/main.libsonnet';

{
  local this = self,
  assert !std.objectHasAll(this, 'alertsCriticalHigh5xxRequests') :
         'alertsCriticalHigh5xxRequests, a count of errors, is replaced by alertsWarningHigh5xxErrorRate and alertsCriticalHigh5xxErrorRate, a percentage of requests.',
  filteringSelector: '',  // set to apply static filters to all queries and alerts, i.e. job="bar"
  groupLabels: ['job'],
  instanceLabels: ['instance'],

  // Dashboard settings
  dashboardTags: [this.uid + '-mixin'],
  uid: 'microsoft-iis',
  dashboardNamePrefix: 'Microsoft IIS',
  dashboardPeriod: 'now-30m',
  dashboardTimezone: commonlib.dashboards.defaultTimezone,
  dashboardRefresh: '1m',

  // Logs configuration
  enableLokiLogs: true,
  logsFilteringSelector: this.filteringSelector,
  logsGroupLabels: this.groupLabels,
  logsInstanceLabels: this.instanceLabels,
  extraLogLabels: ['site'],
  logsVolumeGroupBy: 'site',
  showLogsVolume: true,
  logsExtraFilters: '',
  customAllValue: '.*',  // Override this as desired. '.+' is a good option if you want to ensure a label is present.

  // Alert thresholds
  alertsWarningHigh5xxErrorRate: 5,  // %
  alertsCriticalHigh5xxErrorRate: 10,  // %
  alertsCriticalLowWebsocketConnectionSuccessRate: 80,  // %
  alertsCriticalHighThreadPoolUtilization: 90,  // %
  alertsWarningHighWorkerProcessFailures: 10,  // count
  alertsWarningHighQueueRejectionRate: 5,  // %
  alertsCriticalHighQueueRejectionRate: 10,  // %

  // 'prometheus' reads the metric names of windows_exporter v0.32.0 and later.
  // 'prometheus_pre_0_32' reads the names of v0.31.x, the version Alloy v1.22 embeds.
  // Keep both to cover a fleet that runs both versions.
  metricsSource: ['prometheus', 'prometheus_pre_0_32'],

  signals+: {
    overview: (import './signals/overview.libsonnet')(this),
    cache: (import './signals/cache.libsonnet')(this),
    applications: (import './signals/applications.libsonnet')(this),
  },
}
