local commonlib = import 'common-lib/common/main.libsonnet';

function(this)
  {
    filteringSelector: this.filteringSelector,
    groupLabels: this.groupLabels,
    instanceLabels: this.instanceLabels,
    enableLokiLogs: this.enableLokiLogs,
    aggLevel: 'none',
    aggFunction: 'avg',
    // Keeps the [2m] window that WindowsCPUHighUsage used before the lib moved to signals.
    alertsInterval: '2m',
    discoveryMetric: {
      prometheus: 'windows_cpu_time_seconds_total',
      prometheus_pre_0_32: 'windows_cpu_time_total',
      prometheus_pre_0_31: self.prometheus_pre_0_32,
      prometheus_pre_0_30: self.prometheus_pre_0_32,
    },
    signals: {
      cpuUsage: {
        name: 'CPU usage',
        nameShort: 'CPU',
        type: 'raw',
        description: 'CPU usage percentage',
        unit: 'percent',

        sources: {
          // windows_exporter v0.32.0 renames windows_cpu_time_total to windows_cpu_time_seconds_total.
          prometheus: self.prometheus_pre_0_32 {
            expr: '100 - (avg without (mode,core) (rate(windows_cpu_time_seconds_total{mode="idle", %(queriesSelector)s}[%(interval)s])*100))',
          },
          prometheus_pre_0_32: {
            expr: '100 - (avg without (mode,core) (rate(windows_cpu_time_total{mode="idle", %(queriesSelector)s}[%(interval)s])*100))',
            legendCustomTemplate: 'CPU usage',
          },
          prometheus_pre_0_31: self.prometheus_pre_0_32,
          prometheus_pre_0_30: self.prometheus_pre_0_32,
        },
      },
      cpuUsageByMode: {
        name: 'CPU usage by mode',
        nameShort: 'CPU by mode',
        type: 'raw',
        description: 'CPU usage by mode (user, system, idle, etc.)',
        unit: 'percent',
        aggLevel: 'instance',
        sources: {
          prometheus: self.prometheus_pre_0_32 {
            expr: 'sum by (%(agg)s, mode) (irate(windows_cpu_time_seconds_total{%(queriesSelector)s}[$__rate_interval]))\n/ on (%(agg)s) group_left\nsum by (%(agg)s) (irate(windows_cpu_time_seconds_total{%(queriesSelector)s}[$__rate_interval])) * 100\n',
          },
          prometheus_pre_0_32: {
            expr: 'sum by (%(agg)s, mode) (irate(windows_cpu_time_total{%(queriesSelector)s}[$__rate_interval]))\n/ on (%(agg)s) group_left\nsum by (%(agg)s) (irate(windows_cpu_time_total{%(queriesSelector)s}[$__rate_interval])) * 100\n',
            legendCustomTemplate: '{{ mode }}',
          },
          prometheus_pre_0_31: self.prometheus_pre_0_32,
          prometheus_pre_0_30: self.prometheus_pre_0_32,
        },
      },
      cpuQueueLength: {
        name: 'CPU queue length',
        nameShort: 'Queue',
        type: 'gauge',
        description: 'Average processor queue length',
        unit: 'short',
        sources: {
          prometheus: {
            expr: 'windows_system_processor_queue_length{%(queriesSelector)s}',
            legendCustomTemplate: 'CPU average queue',
          },
        },
      },
    },
  }
