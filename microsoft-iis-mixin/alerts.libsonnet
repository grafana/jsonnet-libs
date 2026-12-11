{
  new(this): {
    local signals = this.signals.applications,
    local poolLabels = std.join(',', this.config.groupLabels + this.config.instanceLabels + ['app']),
    local notRunning = '(%s) == 0' % signals.applicationPoolState.withFilteringSelectorMixin('state="Running"').asRuleExpression(),
    // HTTP.sys rejects every request to a pool that is not running. MicrosoftIISApplicationPoolDown alerts on that pool.
    // The queue rejection alerts leave it out.
    local unlessNotRunning(expr) = '(%s) unless on (%s) (%s)' % [expr, poolLabels, notRunning],
    // A share alone pages on one or two errors in a pool with little traffic.
    // The share alerts also need more than 5 errors or rejections in 5m, the threshold of the 5xx count alert they replaced.
    local withMinimumCount(expr, countSignal) = '(%s) and on (%s) ((%s) > 5)' % [expr, poolLabels, countSignal.asRuleExpression()],
    groups: [
      {
        name: this.config.uid + '-alerts',
        rules: [
          {
            alert: 'MicrosoftIIS5xxRequestErrors',
            expr: withMinimumCount('(%s) > %s' % [signals.errorRate5xx.asRuleExpression(), this.config.alertsWarningHigh5xxErrorRate], signals.errors5xx),
            'for': '5m',
            labels: {
              severity: 'warning',
            },
            annotations: {
              runbook_url: 'https://learn.microsoft.com/en-us/troubleshoot/developer/webapps/iis/site-behavior-performance/troubleshoot-http-error-code#identify-5xx-errors',
              summary: 'A high share of requests to an application return 500 errors.',
              description:
                ('{{ printf "%%.1f" $value }}%% of requests returned 500 errors over the last 5m on {{ $labels.%(instanceLabel)s }} - {{ $labels.app }}, ' +
                 'which is above the threshold of %(alertsWarningHigh5xxErrorRate)s%%.') % this.config,
            },
          },
          {
            alert: 'MicrosoftIIS5xxRequestErrors',
            expr: withMinimumCount('(%s) > %s' % [signals.errorRate5xx.asRuleExpression(), this.config.alertsCriticalHigh5xxErrorRate], signals.errors5xx),
            'for': '5m',
            labels: {
              severity: 'critical',
            },
            annotations: {
              runbook_url: 'https://learn.microsoft.com/en-us/troubleshoot/developer/webapps/iis/site-behavior-performance/troubleshoot-http-error-code#identify-5xx-errors',
              summary: 'A high share of requests to an application return 500 errors.',
              description:
                ('{{ printf "%%.1f" $value }}%% of requests returned 500 errors over the last 5m on {{ $labels.%(instanceLabel)s }} - {{ $labels.app }}, ' +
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
              summary: 'There is a low success rate for WebSocket connections for an application.',
              description:
                ('The success rate for WebSocket connections is {{ printf "%%.0f" $value }}%% over the last 5m on {{ $labels.%(instanceLabel)s }} - {{ $labels.app }}, ' +
                 'which is below the threshold of %(alertsCriticalLowWebsocketConnectionSuccessRate)s%%.') % this.config,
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
              runbook_url: 'https://learn.microsoft.com/en-us/troubleshoot/developer/webapps/iis/www-administration-management/use-registry-keys#registry-keys-that-apply-to-w3tp',
              summary: 'The thread pool utilization is nearing max capacity.',
              description:
                ('The utilization of the IIS native thread pool is at {{ printf "%%.0f" $value }}%% on {{ $labels.%(instanceLabel)s }} - {{ $labels.app }}, ' +
                 'which is above the threshold of %(alertsCriticalHighThreadPoolUtilization)s%%. ' +
                 'It does not count the .NET thread pool that runs ASP.NET requests.') % this.config,
            },
          },
          {
            // windows_exporter reports a pool an administrator stopped in the same state as a pool that
            // the Windows Process Activation Service (WAS) disabled after repeated failures.
            // The alert also requires rejected requests, so a pool stopped on purpose that gets no traffic doesn't fire.
            alert: 'MicrosoftIISApplicationPoolDown',
            expr: '(%s) > 0 and on (%s) (%s)' % [signals.requestQueueRejectionRate.asRuleExpression(), poolLabels, notRunning],
            'for': '5m',
            labels: {
              severity: 'critical',
            },
            annotations: {
              runbook_url: 'https://learn.microsoft.com/en-us/iis/configuration/system.applicationhost/applicationpools/add/failure',
              summary: 'An application pool that is not running is rejecting requests.',
              description:
                ('Application pool {{ $labels.app }} on {{ $labels.%(instanceLabel)s }} is not running, ' +
                 'and HTTP.sys rejected {{ printf "%%.0f" $value }}%% of its requests over the last 5m with a 503.') % this.config,
            },
          },
          {
            alert: 'MicrosoftIISHighQueueRejectionRate',
            expr: unlessNotRunning(withMinimumCount('(%s) > %s' % [signals.requestQueueRejectionRate.asRuleExpression(), this.config.alertsWarningHighQueueRejectionRate], signals.requestQueueRejectionCount)),
            'for': '5m',
            labels: {
              severity: 'warning',
            },
            annotations: {
              runbook_url: 'https://learn.microsoft.com/en-us/iis/configuration/system.applicationhost/applicationpools/add/#attributes',
              summary: 'The request queue of an application pool rejects a high share of requests.',
              description:
                ('The HTTP.sys queue of {{ $labels.%(instanceLabel)s }} - {{ $labels.app }} rejected {{ printf "%%.1f" $value }}%% of requests over the last 5m with a 503, ' +
                 'which is above the threshold of %(alertsWarningHighQueueRejectionRate)s%%. HTTP.sys logs these requests in its HTTPERR log, not in the IIS logs.') % this.config,
            },
          },
          {
            alert: 'MicrosoftIISHighQueueRejectionRate',
            expr: unlessNotRunning(withMinimumCount('(%s) > %s' % [signals.requestQueueRejectionRate.asRuleExpression(), this.config.alertsCriticalHighQueueRejectionRate], signals.requestQueueRejectionCount)),
            'for': '5m',
            labels: {
              severity: 'critical',
            },
            annotations: {
              runbook_url: 'https://learn.microsoft.com/en-us/iis/configuration/system.applicationhost/applicationpools/add/#attributes',
              summary: 'The request queue of an application pool rejects a high share of requests.',
              description:
                ('The HTTP.sys queue of {{ $labels.%(instanceLabel)s }} - {{ $labels.app }} rejected {{ printf "%%.1f" $value }}%% of requests over the last 5m with a 503, ' +
                 'which is above the threshold of %(alertsCriticalHighQueueRejectionRate)s%%. HTTP.sys logs these requests in its HTTPERR log, not in the IIS logs.') % this.config,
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
              runbook_url: 'https://learn.microsoft.com/en-us/iis/configuration/system.applicationhost/applicationpools/add/failure',
              summary: 'There is a high number of worker process failures for an application.',
              description:
                ('The number of worker process failures is at {{ printf "%%.0f" $value }} over the last 5m on {{ $labels.%(instanceLabel)s }} - {{ $labels.app }}, ' +
                 'which is above the threshold of %(alertsWarningHighWorkerProcessFailures)s.') % this.config,
            },
          },
        ],
      },
    ],
  },
}
