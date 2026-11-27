local commonlib = import 'common-lib/common/main.libsonnet';

function(this)
  {
    filteringSelector: this.filteringSelector,
    groupLabels: this.groupLabels,
    instanceLabels: this.instanceLabels,
    enableLokiLogs: this.enableLokiLogs,
    aggLevel: 'instance',
    aggFunction: 'avg',
    discoveryMetric: {
      prometheus: 'ALERTS',
      prometheus_pre_0_32: self.prometheus,
    },
    signals: {
      alertsCritical: {
        name: 'Critical alerts',
        nameShort: 'Critical',
        type: 'raw',
        description: 'Number of critical alerts firing',
        unit: 'short',
        sources: {
          prometheus: {
            expr: 'count by (%(agg)s) (max_over_time(ALERTS{alertstate="firing", severity="critical", %(queriesSelector)s}[1m])) * group by (%(agg)s) (windows_os_info{%(queriesSelector)s})',
          },
        },
      },
      alertsWarning: {
        name: 'Warning alerts',
        nameShort: 'Warning',
        type: 'raw',
        description: 'Number of warning alerts firing',
        unit: 'short',
        sources: {
          prometheus: {
            expr: 'count by (%(agg)s) (max_over_time(ALERTS{alertstate="firing", severity="warning", %(queriesSelector)s}[1m])) * group by (%(agg)s) (windows_os_info{%(queriesSelector)s})',
          },
        },
      },
    },
  }
