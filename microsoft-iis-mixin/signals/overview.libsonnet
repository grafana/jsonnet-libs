// Signals for the Microsoft IIS Overview dashboard
function(this)
  {
    filteringSelector: this.filteringSelector,
    groupLabels: this.groupLabels,
    instanceLabels: this.instanceLabels,
    enableLokiLogs: this.enableLokiLogs,
    aggLevel: 'none',
    aggFunction: 'sum',
    signals: {
      // Requests signals
      requests: {
        name: 'Requests per second',
        type: 'counter',
        description: 'The request rate split by HTTP Method for an IIS site.',
        unit: 'reqps',
        sources: {
          prometheus: {
            expr: 'windows_iis_requests_total{%(queriesSelector)s, site=~"$site"}',
            legendCustomTemplate: '{{site}} - {{method}}',
          },
        },
      },

      lockedErrors: {
        name: 'Locked errors per second',
        type: 'counter',
        description: 'Requests that resulted in locked errors for an IIS site.',
        unit: 'errors/sec',
        sources: {
          prometheus: {
            expr: 'windows_iis_locked_errors_total{%(queriesSelector)s, site=~"$site"}',
            legendCustomTemplate: '{{site}} - locked',
          },
        },
      },

      notFoundErrors: {
        name: 'Not found errors per second',
        type: 'counter',
        description: 'Requests that resulted in not found errors for an IIS site.',
        unit: 'errors/sec',
        sources: {
          prometheus: {
            expr: 'windows_iis_not_found_errors_total{%(queriesSelector)s, site=~"$site"}',
            legendCustomTemplate: '{{site}} - not found',
          },
        },
      },

      // Data transfer signals
      bytesSent: {
        name: 'Bytes sent per second',
        type: 'counter',
        description: 'The traffic sent by an IIS site.',
        unit: 'Bps',
        sources: {
          prometheus: {
            expr: 'windows_iis_sent_bytes_total{%(queriesSelector)s, site=~"$site"}',
            legendCustomTemplate: '{{instance}} - {{site}}',
          },
        },
      },

      bytesReceived: {
        name: 'Bytes received per second',
        type: 'counter',
        description: 'The traffic received by an IIS site.',
        unit: 'Bps',
        sources: {
          prometheus: {
            expr: 'windows_iis_received_bytes_total{%(queriesSelector)s, site=~"$site"}',
            legendCustomTemplate: '{{instance}} - {{site}}',
          },
        },
      },

      filesSent: {
        name: 'Files sent per second',
        type: 'counter',
        description: 'The files sent by an IIS site.',
        unit: 'files',
        sources: {
          prometheus: {
            expr: 'windows_iis_files_sent_total{%(queriesSelector)s, site=~"$site"}',
            rangeFunction: 'increase',
            legendCustomTemplate: '{{instance}} - {{site}}',
          },
        },
      },

      filesReceived: {
        name: 'Files received per second',
        type: 'counter',
        description: 'The files received by an IIS site.',
        unit: 'files',
        sources: {
          prometheus: {
            expr: 'windows_iis_files_received_total{%(queriesSelector)s, site=~"$site"}',
            rangeFunction: 'increase',
            legendCustomTemplate: '{{instance}} - {{site}}',
          },
        },
      },

      // Connection signals
      currentConnections: {
        name: 'Current connections',
        type: 'gauge',
        description: 'The number of current connections to an IIS site.',
        unit: 'none',
        sources: {
          prometheus: {
            expr: 'windows_iis_current_connections{%(queriesSelector)s, site=~"$site"}',
            legendCustomTemplate: '{{instance}} - {{site}}',
          },
        },
      },

      connectionAttempts: {
        name: 'Connection attempts',
        type: 'counter',
        description: 'The rate of attempted connections to an IIS site.',
        unit: 'attempts/s',
        sources: {
          prometheus: {
            expr: 'windows_iis_connection_attempts_all_instances_total{%(queriesSelector)s, site=~"$site"}',
            legendCustomTemplate: '{{instance}} - {{site}}',
          },
        },
      },

      // Server cache signals
      // Raw: a ratio of two counters' rates.
      fileCacheHitRatio: {
        name: 'File cache hit ratio',
        type: 'raw',
        description: 'The current file cache hit ratio for an IIS server.',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: 'sum by (job, instance) (rate(windows_iis_server_file_cache_hits_total{%(queriesSelector)s}[$__rate_interval])) / (sum by (job, instance) (rate(windows_iis_server_file_cache_queries_total{%(queriesSelector)s}[$__rate_interval])) > 0) * 100',
            legendCustomTemplate: '{{job}} - {{instance}}',
          },
        },
      },

      // Raw: a ratio of two counters' rates.
      uriCacheHitRatio: {
        name: 'URI cache hit ratio',
        type: 'raw',
        description: 'The current URI cache hit ratio for an IIS server.',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: 'sum by (job, instance) (rate(windows_iis_server_uri_cache_hits_total{%(queriesSelector)s}[$__rate_interval])) / (sum by (job, instance) (rate(windows_iis_server_uri_cache_queries_total{%(queriesSelector)s}[$__rate_interval])) > 0) * 100',
            legendCustomTemplate: '{{job}} - {{instance}}',
          },
        },
      },

      // Raw: a ratio of two counters' rates.
      metadataCacheHitRatio: {
        name: 'Metadata cache hit ratio',
        type: 'raw',
        description: 'The current metadata cache hit ratio for an IIS server.',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: 'sum by (job, instance) (rate(windows_iis_worker_metadata_cache_hits_total{%(queriesSelector)s}[$__rate_interval])) / (sum by (job, instance) (rate(windows_iis_worker_metadata_cache_queries_total{%(queriesSelector)s}[$__rate_interval])) > 0) * 100',
            legendCustomTemplate: '{{job}} - {{instance}}',
          },
        },
      },

      // Raw: a ratio of two counters' rates.
      outputCacheHitRatio: {
        name: 'Output cache hit ratio',
        type: 'raw',
        description: 'The current output cache hit ratio for an IIS site.',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: 'sum by (job, instance) (rate(windows_iis_server_output_cache_hits_total{%(queriesSelector)s}[$__rate_interval])) / (sum by (job, instance) (rate(windows_iis_server_output_cache_queries_total{%(queriesSelector)s}[$__rate_interval])) > 0) * 100',
            legendCustomTemplate: '{{job}} - {{instance}}',
          },
        },
      },
    },
  }
