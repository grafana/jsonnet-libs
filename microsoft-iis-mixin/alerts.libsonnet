{
  new(this): {
    local by = std.join(', ', this.config.groupLabels + this.config.instanceLabels + ['app']),
    local errorRate5xx = std.rstripChars(
      |||
        sum by (%(by)s) (increase(windows_iis_worker_request_errors_total{%(errorsSelector)s}[5m]))
        /
        sum by (%(by)s) (increase(windows_iis_worker_requests_total{%(filteringSelector)s}[5m]))
        * 100
      ||| % {
        errorsSelector: std.join(', ', ['status_code=~"5.."'] + (if this.config.filteringSelector != '' then [this.config.filteringSelector] else [])),
        filteringSelector: this.config.filteringSelector,
        by: by,
      },
      '\n'
    ),
    groups: [
      {
        name: 'MicrosoftIISAlerts',
        rules: [
          {
            alert: 'MicrosoftIIS5xxRequestErrors',
            expr: '%s > %s' % [errorRate5xx, this.config.alertsWarningHigh5xxErrorRate],
            'for': '5m',
            labels: {
              severity: 'warning',
            },
            annotations: {
              summary: 'A high share of requests to an application return 5xx errors.',
              description:
                ('{{ printf "%%.1f" $value }}%% of requests returned 5xx errors over the last 5m on {{ $labels.instance }} - {{ $labels.app }}, ' +
                 'which is above the threshold of %(alertsWarningHigh5xxErrorRate)s%%.') % this.config,
            },
          },
          {
            alert: 'MicrosoftIIS5xxRequestErrors',
            expr: '%s > %s' % [errorRate5xx, this.config.alertsCriticalHigh5xxErrorRate],
            'for': '5m',
            labels: {
              severity: 'critical',
            },
            annotations: {
              summary: 'A high share of requests to an application return 5xx errors.',
              description:
                ('{{ printf "%%.1f" $value }}%% of requests returned 5xx errors over the last 5m on {{ $labels.instance }} - {{ $labels.app }}, ' +
                 'which is above the threshold of %(alertsCriticalHigh5xxErrorRate)s%%.') % this.config,
            },
          },
          {
            alert: 'MicrosoftIISSuccessRateForWebsocket',
            expr: |||
              sum by (%(by)s) (increase(windows_iis_worker_websocket_connection_accepted_total{%(filteringSelector)s}[5m]))
              /
              (sum by (%(by)s) (increase(windows_iis_worker_websocket_connection_attempts_total{%(filteringSelector)s}[5m])) > 0)
              * 100 < %(alertsCriticalLowWebsocketConnectionSuccessRate)s
            ||| % (this.config { by: by }),
            'for': '5m',
            labels: {
              severity: 'critical',
            },
            annotations: {
              summary: 'There is a low success rate for websocket connections for an application.',
              description:
                ('The success rate for websocket connections is {{ printf "%%.0f" $value }} over the last 5m on {{ $labels.instance }} - {{ $labels.app }}, ' +
                 'which is below the threshold of %(alertsCriticalLowWebsocketConnectionSuccessRate)s.') % this.config,
            },
          },
          {
            alert: 'MicrosoftIISThreadpoolUtilization',
            expr: |||
              sum by (%(by)s) (windows_iis_worker_threads{%(filteringSelector)s})
              /
              clamp_min(sum by (%(by)s) (windows_iis_worker_max_threads{%(filteringSelector)s}), 1)
              * 100 > %(alertsCriticalHighThreadPoolUtilization)s
            ||| % (this.config { by: by }),
            'for': '5m',
            labels: {
              severity: 'critical',
            },
            annotations: {
              summary: 'The thread pool utilization is nearing max capacity.',
              description:
                ('The threadpool utilization is at {{ printf "%%.0f" $value }} over the last 5m on {{ $labels.instance }} - {{ $labels.app }}, ' +
                 'which is above the threshold of %(alertsCriticalHighThreadPoolUtilization)s.') % this.config,
            },
          },
          {
            alert: 'MicrosoftIISWorkerProcessFailures',
            expr: |||
              increase(windows_iis_total_worker_process_failures{%(filteringSelector)s}[5m]) > %(alertsWarningHighWorkerProcessFailures)s
            ||| % this.config,
            'for': '5m',
            labels: {
              severity: 'warning',
            },
            annotations: {
              summary: 'There are a high number of worker process failures for an application.',
              description:
                ('The number of worker process failures is at {{ printf "%%.0f" $value }} over the last 5m on {{ $labels.instance }} - {{ $labels.app }}, ' +
                 'which is above the threshold of %(alertsWarningHighWorkerProcessFailures)s.') % this.config,
            },
          },
        ],
      },
    ],
  },
}
