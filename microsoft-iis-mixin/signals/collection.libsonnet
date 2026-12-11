// Signals for the Microsoft IIS overview dashboard, per server. up has no site label.
function(this)
  {
    filteringSelector: this.filteringSelector,
    groupLabels: this.groupLabels,
    instanceLabels: this.instanceLabels,
    enableLokiLogs: this.enableLokiLogs,
    aggLevel: 'instance',
    aggFunction: 'max',
    discoveryMetric: {
      prometheus: 'windows_iis_requests_total',
      prometheus_pre_0_32: self.prometheus,
    },
    signals: {
      up: {
        name: 'Collection status',
        type: 'gauge',
        description: 'Whether the last scrape of the Windows exporter on each server succeeded.',
        unit: 'short',
        sources: {
          prometheus: {
            // With Job set to All, up alone would list every target, so the stat keeps the servers
            // that reported IIS metrics in the last hour.
            expr: 'up{%(queriesSelector)s} and on (%(agg)s) group by (%(agg)s) (last_over_time(windows_iis_requests_total{%(queriesSelector)s}[1h]))',
          },
        },
      },
    },
  }
