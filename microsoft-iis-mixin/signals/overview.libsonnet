// Signals for the Microsoft IIS overview dashboard, per site
function(this)
  local server = '{{%s}}' % this.instanceLabel;
  {
    filteringSelector: this.filteringSelector,
    groupLabels: this.groupLabels,
    instanceLabels: this.instanceLabels + ['site'],
    enableLokiLogs: this.enableLokiLogs,
    aggLevel: 'instance',
    aggFunction: 'sum',
    discoveryMetric: {
      prometheus: 'windows_iis_requests_total',
      prometheus_pre_0_32: self.prometheus,
    },
    signals: {
      // Requests signals
      requests: {
        name: 'Requests',
        type: 'counter',
        description: 'Requests per second to each site, by HTTP method.',
        unit: 'reqps',
        sources: {
          prometheus: {
            expr: 'windows_iis_requests_total{%(queriesSelector)s}',
            aggKeepLabels: ['method'],
            legendCustomTemplate: '%s - {{site}} - {{method}}' % server,
          },
        },
      },

      lockedErrors: {
        name: 'Locked errors',
        type: 'counter',
        description: 'Requests per second to each site that failed because the resource was locked.',
        unit: 'errors/sec',
        sources: {
          prometheus: {
            expr: 'windows_iis_locked_errors_total{%(queriesSelector)s}',
            legendCustomTemplate: '%s - {{site}} - locked' % server,
          },
        },
      },

      notFoundErrors: {
        name: 'Not found errors',
        type: 'counter',
        description: 'Requests per second to each site that failed because the resource was not found.',
        unit: 'errors/sec',
        sources: {
          prometheus: {
            expr: 'windows_iis_not_found_errors_total{%(queriesSelector)s}',
            legendCustomTemplate: '%s - {{site}} - not found' % server,
          },
        },
      },

      // Data transfer signals
      bytesSent: {
        name: 'Traffic sent',
        type: 'counter',
        description: 'Bytes per second each site sends.',
        unit: 'Bps',
        sources: {
          prometheus: {
            expr: 'windows_iis_sent_bytes_total{%(queriesSelector)s}',
            legendCustomTemplate: '%s - {{site}}' % server,
          },
        },
      },

      bytesReceived: {
        name: 'Traffic received',
        type: 'counter',
        description: 'Bytes per second each site receives.',
        unit: 'Bps',
        sources: {
          prometheus: {
            expr: 'windows_iis_received_bytes_total{%(queriesSelector)s}',
            legendCustomTemplate: '%s - {{site}}' % server,
          },
        },
      },

      filesSent: {
        name: 'Files sent',
        type: 'counter',
        description: 'Files each site sent in each interval of the graph.',
        unit: 'files',
        sources: {
          prometheus: {
            expr: 'windows_iis_files_sent_total{%(queriesSelector)s}',
            rangeFunction: 'increase',
            legendCustomTemplate: '%s - {{site}}' % server,
          },
        },
      },

      filesReceived: {
        name: 'Files received',
        type: 'counter',
        description: 'Files each site received in each interval of the graph.',
        unit: 'files',
        sources: {
          prometheus: {
            expr: 'windows_iis_files_received_total{%(queriesSelector)s}',
            rangeFunction: 'increase',
            legendCustomTemplate: '%s - {{site}}' % server,
          },
        },
      },

      // Connection signals
      currentConnections: {
        name: 'Current connections',
        type: 'gauge',
        description: 'Connections open to each site.',
        unit: 'short',
        sources: {
          prometheus: {
            expr: 'windows_iis_current_connections{%(queriesSelector)s}',
            legendCustomTemplate: '%s - {{site}}' % server,
          },
        },
      },

      connectionAttempts: {
        name: 'Attempted connections',
        type: 'counter',
        description: 'Connection attempts per second to each site.',
        unit: 'attempts/s',
        sources: {
          prometheus: {
            expr: 'windows_iis_connection_attempts_all_instances_total{%(queriesSelector)s}',
            legendCustomTemplate: '%s - {{site}}' % server,
          },
        },
      },
    },
  }
