local commonlib = import 'common-lib/common/main.libsonnet';

{
  local this = self,
  filteringSelector: '',
  groupLabels: ['job', 'mongodb_cluster'],
  instanceLabels: ['service_name', 'instance'],
  uid: 'mongodb',
  dashboardTags: [self.uid, self.uid + '-mixin'],
  dashboardNamePrefix: 'MongoDB',
  dashboardPeriod: 'now-1h',
  dashboardTimezone: commonlib.dashboards.defaultTimezone,
  dashboardRefresh: '1m',
  metricsSource: ['percona_mongodb'],

  // Logging configuration
  enableLokiLogs: true,
  logsFilteringSelector: self.filteringSelector,
  logsGroupLabels: self.groupLabels,
  logsInstanceLabels: self.instanceLabels,
  extraLogLabels: ['level'],
  logsVolumeGroupBy: 'level',
  showLogsVolume: true,
  logsExtraFilters: '',
  customAllValue: '.+',

  // Alerts configuration
  alertsCriticalReplicationLag: 60,  // seconds
  alertsWarningCursorsOpen: 10000,  // count
  alertsWarningCursorsTimeouts: 100,  // count per 1m
  alertsWarningConnectionUtilization: 80,  // percent
  alertsWarningVirtualMemoryRatio: 3,  // ratio

  // Signals configuration
  signals+: {
    overview: (import './signals/overview.libsonnet')(this),
    instance: (import './signals/instance.libsonnet')(this),
    replicaset: (import './signals/replicaset.libsonnet')(this),
    cluster: (import './signals/cluster.libsonnet')(this),
    alerts: (import './signals/alerts.libsonnet')(this),
  },
}
