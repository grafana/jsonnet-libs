{
  new(this): {
    local signals = this.signals.applications,
    groups: [
      {
        name: 'MicrosoftIISAlerts',
        rules: [
          {
            alert: 'MicrosoftIIS5xxRequestErrors',
            expr: '(%s) > %s' % [signals.errorRate5xx.asRuleExpression(), this.config.alertsWarningHigh5xxErrorRate],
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
            expr: '(%s) > %s' % [signals.errorRate5xx.asRuleExpression(), this.config.alertsCriticalHigh5xxErrorRate],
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
            expr: '(%s) < %s' % [signals.websocketConnectionSuccessRate.asRuleExpression(), this.config.alertsCriticalLowWebsocketConnectionSuccessRate],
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
            expr: '(%s) > %s' % [signals.threadPoolUtilization.asRuleExpression(), this.config.alertsCriticalHighThreadPoolUtilization],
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
            expr: '(%s) > %s' % [signals.workerProcessFailures.asRuleExpression(), this.config.alertsWarningHighWorkerProcessFailures],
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
