// Signals for the Microsoft IIS applications dashboard, per application pool

// The request queue panels' Application filter and alerts need the pool name in app.
// windows_exporter v0.31 puts it in site, so a selector on app would drop every v0.31 series.
// The v0.31 sources copy site to app and filter through the application pool state metric, which has app.
local pre032Queue(expr) =
  'label_replace(' + expr + ', "app", "$1", "site", "(.+)")'
  + ' and on (%(agg)s) windows_iis_current_application_pool_state{%(queriesSelector)s}';

function(this)
  local server = '{{%s}}' % this.instanceLabel;
  {
    filteringSelector: this.filteringSelector,
    groupLabels: this.groupLabels,
    instanceLabels: this.instanceLabels,
    enableLokiLogs: this.enableLokiLogs,
    aggLevel: 'instance',
    aggFunction: 'sum',
    aggKeepLabels: ['app'],
    discoveryMetric: {
      prometheus: 'windows_iis_current_application_pool_state',
      prometheus_pre_0_32: self.prometheus,
    },
    legendCustomTemplate: '%s - {{app}}' % server,
    signals: {
      // Worker request signals
      workerRequests: {
        name: 'Requests',
        type: 'counter',
        description: 'Requests per second each application pool handles.',
        unit: 'reqps',
        sources: {
          prometheus: {
            expr: 'windows_iis_worker_requests_total{%(queriesSelector)s}',
          },
        },
      },

      workerRequestErrors: {
        name: 'Request errors',
        type: 'counter',
        description: 'Responses per second from each application pool with the status code 401, 403, 404 or 500.',
        unit: 'reqps',
        sources: {
          prometheus: {
            expr: 'windows_iis_worker_request_errors_total{%(queriesSelector)s}',
            aggKeepLabels: ['app', 'status_code'],
            legendCustomTemplate: '%s - {{app}} - {{status_code}}' % server,
          },
        },
      },

      // Raw: a ratio of two counters' rates.
      // windows_exporter v0.32.0 adds windows_iis_worker_responses_total, the denominator of the 5xx share.
      // v0.32 still reports windows_iis_worker_requests_total. With both metrics sources, their queries are joined
      // with or, so without the unless a v0.32 pool would also match the v0.31 form, which divides by requests.
      errorRate5xx: {
        name: '5xx error rate',
        type: 'raw',
        description: 'Share of responses from each application pool with the status code 500. windows_exporter reports no other 5xx code.',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: |||
              sum by (%(agg)s) (rate(windows_iis_worker_request_errors_total{status_code=~"5..", %(queriesSelector)s}[%(interval)s]))
              /
              sum by (%(agg)s) (rate(windows_iis_worker_responses_total{%(queriesSelector)s}[%(interval)s]))
              * 100
            |||,
          },
          prometheus_pre_0_32: {
            expr: |||
              (
                sum by (%(agg)s) (rate(windows_iis_worker_request_errors_total{status_code=~"5..", %(queriesSelector)s}[%(interval)s]))
                /
                sum by (%(agg)s) (rate(windows_iis_worker_requests_total{%(queriesSelector)s}[%(interval)s]))
                * 100
              )
              unless on (%(agg)s)
              sum by (%(agg)s) (windows_iis_worker_responses_total{%(queriesSelector)s})
            |||,
          },
        },
      },

      // Raw: the 5xx alerts need a count of errors over their window. A counter signal would give a rate per second.
      errors5xx: {
        name: '5xx errors',
        type: 'raw',
        description: 'Responses from each application pool with the status code 500 over the interval.',
        unit: 'short',
        sources: {
          prometheus: {
            expr: 'sum by (%(agg)s) (increase(windows_iis_worker_request_errors_total{status_code=~"5..", %(queriesSelector)s}[%(interval)s]))',
          },
        },
      },

      // HTTP.sys request queue signals. HTTP.sys keeps one queue for each application pool.
      requestQueueSize: {
        name: 'Request queue size',
        type: 'gauge',
        description: 'Requests waiting in the HTTP.sys queue of each application pool for a worker process to take them.',
        unit: 'short',
        sources: {
          // windows_exporter v0.31 reports this metric under the same name, without app.
          // app!="" leaves those series to the prometheus_pre_0_32 source.
          prometheus: {
            expr: 'windows_iis_http_requests_current_queue_size{app!="", %(queriesSelector)s}',
          },
          prometheus_pre_0_32: {
            expr: pre032Queue('windows_iis_http_requests_current_queue_size{site!="", %(queriesSelector)s}'),
          },
        },
      },

      requestQueueOldestAge: {
        name: 'Oldest queued request age',
        type: 'gauge',
        aggFunction: 'max',
        description: 'How long the oldest request in the HTTP.sys queue of each application pool has waited. An empty queue shows no value.',
        unit: 's',
        sources: {
          prometheus: {
            expr: 'windows_iis_http_requests_max_queue_item_age_seconds{%(queriesSelector)s}',
          },
          // v0.31 reports a large negative age while the queue is empty.
          prometheus_pre_0_32: {
            expr: pre032Queue('(windows_iis_http_requests_max_queue_item_age{site!="", %(queriesSelector)s} >= 0)'),
          },
        },
      },

      // Raw: the v0.31 source copies site to app and joins the pool state metric between the rate and the sum.
      requestQueueRejections: {
        name: 'Rejected requests',
        type: 'raw',
        description: 'Requests per second that the HTTP.sys queue of each application pool rejected with a 503, because the queue was full or the pool was not running. HTTP.sys logs them in its HTTPERR log, not in the IIS logs.',
        unit: 'reqps',
        sources: {
          prometheus: {
            expr: 'sum by (%(agg)s) (rate(windows_iis_http_requests_rejected_total{%(queriesSelector)s}[%(interval)s]))',
          },
          prometheus_pre_0_32: {
            expr: 'sum by (%(agg)s) (' + pre032Queue('rate(windows_iis_http_request_total_rejected_request{site!="", %(queriesSelector)s}[%(interval)s])') + ')',
          },
        },
      },

      // Raw: a ratio of two counters' rates. The arrivals counter also counts rejected requests.
      requestQueueRejectionRate: {
        name: 'Queue rejection rate',
        type: 'raw',
        description: 'Share of requests to each application pool that its HTTP.sys queue rejected.',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: |||
              sum by (%(agg)s) (rate(windows_iis_http_requests_rejected_total{%(queriesSelector)s}[%(interval)s]))
              /
              (sum by (%(agg)s) (rate(windows_iis_http_requests_arrived_total{%(queriesSelector)s}[%(interval)s])) > 0)
              * 100
            |||,
          },
          prometheus_pre_0_32: {
            expr: |||
              sum by (%%(agg)s) (%s)
              /
              (sum by (%%(agg)s) (%s) > 0)
              * 100
            ||| % [
              pre032Queue('rate(windows_iis_http_request_total_rejected_request{site!="", %(queriesSelector)s}[%(interval)s])'),
              pre032Queue('rate(windows_iis_http_requests_arrival_rate{site!="", %(queriesSelector)s}[%(interval)s])'),
            ],
          },
        },
      },

      // Raw: the queue rejection alerts need a count of rejections over their window. A counter signal would give a rate per second.
      requestQueueRejectionCount: {
        name: 'Rejected requests count',
        type: 'raw',
        description: 'Requests that the HTTP.sys queue of each application pool rejected with a 503 over the interval.',
        unit: 'short',
        sources: {
          prometheus: {
            expr: 'sum by (%(agg)s) (increase(windows_iis_http_requests_rejected_total{%(queriesSelector)s}[%(interval)s]))',
          },
          prometheus_pre_0_32: {
            expr: 'sum by (%(agg)s) (' + pre032Queue('increase(windows_iis_http_request_total_rejected_request{site!="", %(queriesSelector)s}[%(interval)s])') + ')',
          },
        },
      },

      // WebSocket signals
      websocketConnectionAttempts: {
        name: 'WebSocket connection attempts',
        type: 'counter',
        description: 'WebSocket connection attempts per second to each application pool.',
        unit: 'attempts/s',
        sources: {
          prometheus: {
            expr: 'windows_iis_worker_websocket_connection_attempts_total{%(queriesSelector)s}',
          },
        },
      },

      // Raw: a ratio of two counters' rates.
      websocketConnectionSuccessRate: {
        name: 'WebSocket connection success rate',
        type: 'raw',
        description: 'Share of WebSocket connection attempts to each application pool that were accepted. Pools with no attempts show no value.',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: 'sum by (%(agg)s) (rate(windows_iis_worker_websocket_connection_accepted_total{%(queriesSelector)s}[%(interval)s])) / (sum by (%(agg)s) (rate(windows_iis_worker_websocket_connection_attempts_total{%(queriesSelector)s}[%(interval)s])) > 0) * 100',
          },
        },
      },

      currentWorkerThreads: {
        name: 'Current worker threads',
        type: 'gauge',
        description: 'Busy threads in each application pool. It counts IIS native threads. ASP.NET requests run on the .NET thread pool, which it does not count.',
        unit: 'short',
        sources: {
          prometheus: {
            // windows_exporter v0.29 and earlier also report state="idle", with the same value as busy.
            expr: 'windows_iis_worker_threads{state="busy", %(queriesSelector)s}',
            aggKeepLabels: ['app'],
            legendCustomTemplate: '%s - {{app}}' % server,
          },
        },
      },

      // Raw: a ratio of two gauges.
      threadPoolUtilization: {
        name: 'Thread pool utilization',
        type: 'raw',
        description: 'Busy IIS native threads in each application pool, as a share of the pool maximum.',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: 'sum by (%(agg)s) (windows_iis_worker_threads{state="busy", %(queriesSelector)s}) / clamp_min(sum by (%(agg)s) (windows_iis_worker_max_threads{%(queriesSelector)s}), 1) * 100',
          },
        },
      },

      // Application pool signals
      currentWorkerProcesses: {
        name: 'Current worker processes',
        type: 'gauge',
        description: 'Worker processes running for each application pool.',
        unit: 'short',
        sources: {
          prometheus: {
            expr: 'windows_iis_current_worker_processes{%(queriesSelector)s}',
          },
        },
      },

      applicationPoolState: {
        name: 'Application pool state',
        type: 'gauge',
        description: 'The state of each application pool. The series for the current state has the value 1.',
        unit: 'short',
        sources: {
          prometheus: {
            expr: 'windows_iis_current_application_pool_state{%(queriesSelector)s}',
            aggKeepLabels: ['app', 'state'],
            legendCustomTemplate: '%s - {{app}} - {{state}}' % server,
          },
        },
      },

      // Worker process failure signals. windows_exporter v0.32.0 renames these metrics.
      workerProcessFailures: {
        name: 'Worker process failures',
        type: 'counter',
        description: 'Worker process failures per minute in each application pool.',
        unit: 'none',
        sources: {
          prometheus: {
            expr: 'windows_iis_worker_process_failures_total{%(queriesSelector)s}',
            rangeFunction: 'increase',
          },
          prometheus_pre_0_32: {
            expr: 'windows_iis_total_worker_process_failures{%(queriesSelector)s}',
            rangeFunction: 'increase',
          },
        },
      },

      workerProcessStartupFailures: {
        name: 'Worker process startup failures',
        type: 'counter',
        description: 'Worker processes per minute in each application pool that failed to start.',
        unit: 'none',
        sources: {
          prometheus: {
            expr: 'windows_iis_worker_process_startup_failures_total{%(queriesSelector)s}',
            rangeFunction: 'increase',
          },
          prometheus_pre_0_32: {
            expr: 'windows_iis_total_worker_process_startup_failures{%(queriesSelector)s}',
            rangeFunction: 'increase',
          },
        },
      },

      workerProcessShutdownFailures: {
        name: 'Worker process shutdown failures',
        type: 'counter',
        description: 'Worker processes per minute in each application pool that failed to shut down.',
        unit: 'none',
        sources: {
          prometheus: {
            expr: 'windows_iis_worker_process_shutdown_failures_total{%(queriesSelector)s}',
            rangeFunction: 'increase',
          },
          prometheus_pre_0_32: {
            expr: 'windows_iis_total_worker_process_shutdown_failures{%(queriesSelector)s}',
            rangeFunction: 'increase',
          },
        },
      },

      workerProcessPingFailures: {
        name: 'Worker process ping failures',
        type: 'counter',
        description: 'Worker processes per minute in each application pool that failed to answer a ping from IIS.',
        unit: 'none',
        sources: {
          prometheus: {
            expr: 'windows_iis_worker_process_ping_failures_total{%(queriesSelector)s}',
            rangeFunction: 'increase',
          },
          prometheus_pre_0_32: {
            expr: 'windows_iis_total_worker_process_ping_failures{%(queriesSelector)s}',
            rangeFunction: 'increase',
          },
        },
      },

      // Worker cache signals
      // Raw: a ratio of two counters' rates.
      workerFileCacheHitRatio: {
        name: 'Worker file cache hit ratio',
        type: 'raw',
        description: 'Share of file cache lookups in each application pool that found the file in the cache.',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: 'sum by (%(agg)s) (rate(windows_iis_worker_file_cache_hits_total{%(queriesSelector)s}[%(interval)s])) / (sum by (%(agg)s) (rate(windows_iis_worker_file_cache_queries_total{%(queriesSelector)s}[%(interval)s])) > 0) * 100',
          },
        },
      },

      // Raw: a ratio of two counters' rates.
      workerUriCacheHitRatio: {
        name: 'Worker URI cache hit ratio',
        type: 'raw',
        description: 'Share of URI cache lookups in each application pool that found the URI in the cache.',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: 'sum by (%(agg)s) (rate(windows_iis_worker_uri_cache_hits_total{%(queriesSelector)s}[%(interval)s])) / (sum by (%(agg)s) (rate(windows_iis_worker_uri_cache_queries_total{%(queriesSelector)s}[%(interval)s])) > 0) * 100',
          },
        },
      },

      // Raw: a ratio of two counters' rates.
      workerMetadataCacheHitRatio: {
        name: 'Worker metadata cache hit ratio',
        type: 'raw',
        description: 'Share of metadata cache lookups in each application pool that found the metadata in the cache.',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: 'sum by (%(agg)s) (rate(windows_iis_worker_metadata_cache_hits_total{%(queriesSelector)s}[%(interval)s])) / (sum by (%(agg)s) (rate(windows_iis_worker_metadata_cache_queries_total{%(queriesSelector)s}[%(interval)s])) > 0) * 100',
          },
        },
      },

      // Raw: a ratio of two counters' rates.
      workerOutputCacheHitRatio: {
        name: 'Worker output cache hit ratio',
        type: 'raw',
        description: 'Share of output cache lookups in each application pool that found the response in the cache.',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: 'sum by (%(agg)s) (rate(windows_iis_worker_output_cache_hits_total{%(queriesSelector)s}[%(interval)s])) / (sum by (%(agg)s) (rate(windows_iis_worker_output_queries_total{%(queriesSelector)s}[%(interval)s])) > 0) * 100',
          },
        },
      },
    },
  }
