local commonlib = import 'common-lib/common/main.libsonnet';

{
  local this = self,
  assert !std.objectHasAll(this, 'alertsCriticalHigh5xxRequests') :
         'alertsCriticalHigh5xxRequests, a count of errors, is replaced by alertsWarningHigh5xxErrorRate and alertsCriticalHigh5xxErrorRate, a percentage of requests.',
  filteringSelector: '',  // set to apply static filters to all queries and alerts, i.e. job="bar"
  groupLabels: ['job'],
  instanceLabels: ['instance'],
  logLabels: ['job', 'instance'],


  // Dashboard settings
  dashboardTags: [this.uid + '-mixin'],
  uid: 'microsoft-iis',
  dashboardNamePrefix: 'Microsoft IIS',
  dashboardPeriod: 'now-30m',
  dashboardTimezone: commonlib.dashboards.defaultTimezone,
  dashboardRefresh: '1m',

  // Logs configuration
  enableLokiLogs: true,
  customAllValue: '.*',  // Override this as desired. '.+' is a good option if you want to ensure a label is present.
  extraLogLabels: ['level'],  // Required by logs-lib
  logsVolumeGroupBy: 'level',
  showLogsVolume: true,

  // Alert thresholds
  alertsWarningHigh5xxErrorRate: 5,  // %
  alertsCriticalHigh5xxErrorRate: 10,  // %
  alertsCriticalLowWebsocketConnectionSuccessRate: 80,  // %
  alertsCriticalHighThreadPoolUtilization: 90,  // %
  alertsWarningHighWorkerProcessFailures: 10,  // count

  // Metrics source
  metricsSource: ['prometheus'],

  // Signal definitions grouped by dashboard
  signals+: {
    overview: (import './signals/overview.libsonnet')(this),
    applications: (import './signals/applications.libsonnet')(this),
  },
}
