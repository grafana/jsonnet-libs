function(this)
  {
    filteringSelector: this.filteringSelector,
    groupLabels: this.groupLabels,
    instanceLabels: this.instanceLabels,
    enableLokiLogs: this.enableLokiLogs,

    aggLevel: 'instance',
    aggFunction: 'avg',
    discoveryMetric: {
      percona_mongodb: 'mongodb_up',
    },
    signals: {
      uptime: {
        name: 'Uptime',
        description: 'The uptime of the MongoDB instance.',
        type: 'gauge',
        unit: 's',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_instance_uptime_seconds{%(queriesSelector)s}',
            legendCustomTemplate: '%(aggLegend)s',
          },
        },
      },
      replicaSetState: {
        name: 'Replica set state',
        description: 'An integer between 0 and 10 that represents the replica state of the current member. See https://www.mongodb.com/docs/manual/reference/replica-states/ for the meaning of each value.',
        type: 'gauge',
        unit: 'short',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongod_replset_my_state{%(queriesSelector)s}',
            legendCustomTemplate: '%(aggLegend)s',
          },
        },
      },
      qps: {
        name: 'QPS',
        description: 'Queries per second.',
        type: 'counter',
        unit: 'ops',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_op_counters_total{type!="command", %(queriesSelector)s}',
            rangeFunction: 'irate',
            legendCustomTemplate: '%(aggLegend)s',
          },
        },
      },
      commandLatency: {
        name: 'Command latency',
        description: 'Average command latency in microseconds.',
        type: 'raw',
        unit: 'µs',
        sources: {
          percona_mongodb: {
            expr: '%(aggFunction)s by (%(agg)s) (irate(mongodb_mongod_op_latencies_latency_total{type="command", %(queriesSelector)s}[%(interval)s]) / (irate(mongodb_mongod_op_latencies_ops_total{type="command", %(queriesSelector)s}[%(interval)s]) > 0))',
            legendCustomTemplate: '%(aggLegend)s',
          },
        },
      },
      connectionsCurrent: {
        name: 'Current connections',
        description: 'The number of current connections to the MongoDB instance.',
        type: 'gauge',
        unit: 'short',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_connections{state="current", %(queriesSelector)s}',
            legendCustomTemplate: '%(aggLegend)s',
          },
        },
      },
      // Performance signals
      opCountersTotal: {
        name: 'Operations by type',
        description: 'Operations per second by type. Series that stay at zero over the range are hidden.',
        type: 'raw',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: |||
              %(aggFunction)s by (%(agg)s) (
                irate(mongodb_op_counters_total{type!="command", %(queriesSelector)s}[%(interval)s])
              )
              and
              %(aggFunction)s by (%(agg)s) (
                increase(mongodb_op_counters_total{type!="command", %(queriesSelector)s}[$__range])
              ) > 0
            |||,
            aggKeepLabels: ['type'],
            legendCustomTemplate: '%(aggLegend)s - {{type}}',
          },
        },
      },
      opCountersReplTotal: {
        name: 'Replication operations',
        description: 'Replication operations per second by type. Series that stay at zero over the range are hidden.',
        type: 'raw',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: |||
              %(aggFunction)s by (%(agg)s) (
                irate(mongodb_mongod_op_counters_repl_total{type!~"(command|query|getmore)", %(queriesSelector)s}[%(interval)s])
              )
              and
              %(aggFunction)s by (%(agg)s) (
                increase(mongodb_mongod_op_counters_repl_total{type!~"(command|query|getmore)", %(queriesSelector)s}[$__range])
              ) > 0
            |||,
            aggKeepLabels: ['type'],
            legendCustomTemplate: '%(aggLegend)s - {{type}}',
          },
        },
      },
      ttlDeletedDocuments: {
        name: 'Documents deleted by TTL',
        description: 'Rate of documents deleted by TTL indexes.',
        type: 'counter',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongod_metrics_ttl_deleted_documents_total{%(queriesSelector)s}',
            rangeFunction: 'irate',
            legendCustomTemplate: '%(aggLegend)s - TTL deleted',
          },
        },
      },
      documentOps: {
        name: 'Document operations',
        description: 'Document operations per second by state. Series that stay at zero over the range are hidden.',
        type: 'raw',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: |||
              %(aggFunction)s by (%(agg)s) (
                irate(mongodb_mongod_metrics_document_total{%(queriesSelector)s}[%(interval)s])
              )
              and
              %(aggFunction)s by (%(agg)s) (
                increase(mongodb_mongod_metrics_document_total{%(queriesSelector)s}[$__range])
              ) > 0
            |||,
            aggKeepLabels: ['state'],
            legendCustomTemplate: '%(aggLegend)s - {{state}}',
          },
        },
      },
      latencyDetail: {
        name: 'Latency detail',
        description: 'Average operation latency by type in microseconds.',
        type: 'raw',
        unit: 'µs',
        sources: {
          percona_mongodb: {
            expr: '%(aggFunction)s by (%(agg)s) (irate(mongodb_mongod_op_latencies_latency_total{%(queriesSelector)s}[%(interval)s]) / (irate(mongodb_mongod_op_latencies_ops_total{%(queriesSelector)s}[%(interval)s]) > 0))',
            aggKeepLabels: ['type'],
            legendCustomTemplate: '%(aggLegend)s - {{type}}',
          },
        },
      },
      queuedOps: {
        name: 'Queued operations',
        description: 'Number of operations queued due to a lock. Series that stay at zero over the range are hidden.',
        type: 'raw',
        unit: 'short',
        sources: {
          percona_mongodb: {
            expr: |||
              %(aggFunction)s by (%(agg)s) (
                mongodb_mongod_global_lock_current_queue{%(queriesSelector)s}
              )
              and
              %(aggFunction)s by (%(agg)s) (
                max_over_time(mongodb_mongod_global_lock_current_queue{%(queriesSelector)s}[$__range])
              ) > 0
            |||,
            aggKeepLabels: ['type'],
            legendCustomTemplate: '%(aggLegend)s - {{type}}',
          },
        },
      },
      cursorsOpen: {
        name: 'Cursors',
        description: 'Number of open cursors by state. Series that stay at zero over the range are hidden.',
        type: 'raw',
        unit: 'short',
        sources: {
          percona_mongodb: {
            expr: |||
              %(aggFunction)s by (%(agg)s) (
                mongodb_mongod_metrics_cursor_open{%(queriesSelector)s}
              )
              and
              %(aggFunction)s by (%(agg)s) (
                max_over_time(mongodb_mongod_metrics_cursor_open{%(queriesSelector)s}[$__range])
              ) > 0
            |||,
            aggKeepLabels: ['state'],
            legendCustomTemplate: '%(aggLegend)s - {{state}}',
          },
        },
      },
      queryExecutor: {
        name: 'Scanned and moved objects',
        description: 'Rate of index keys and documents scanned by the query executor. Series that stay at zero over the range are hidden.',
        type: 'raw',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: |||
              %(aggFunction)s by (%(agg)s) (
                irate(mongodb_mongod_metrics_query_executor_total{%(queriesSelector)s}[%(interval)s])
              )
              and
              %(aggFunction)s by (%(agg)s) (
                increase(mongodb_mongod_metrics_query_executor_total{%(queriesSelector)s}[$__range])
              ) > 0
            |||,
            aggKeepLabels: ['state'],
            legendCustomTemplate: '%(aggLegend)s - {{state}}',
          },
        },
      },
      recordMoves: {
        name: 'Record moves',
        description: 'Rate of record moves.',
        type: 'counter',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongod_metrics_record_moves_total{%(queriesSelector)s}',
            rangeFunction: 'rate',
            legendCustomTemplate: '%(aggLegend)s - moved',
          },
        },
      },
      asserts: {
        name: 'Assert events',
        description: 'Rate of assert events by type. Series that stay at zero over the range are hidden.',
        type: 'raw',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: |||
              %(aggFunction)s by (%(agg)s) (
                irate(mongodb_asserts_total{%(queriesSelector)s}[%(interval)s])
              )
              and
              %(aggFunction)s by (%(agg)s) (
                increase(mongodb_asserts_total{%(queriesSelector)s}[$__range])
              ) > 0
            |||,
            aggKeepLabels: ['type'],
            legendCustomTemplate: '%(aggLegend)s - {{type}}',
          },
        },
      },
      getLastErrorNum: {
        name: 'getLastError write operations',
        description: 'Rate of getLastError write operations.',
        type: 'counter',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongod_metrics_get_last_error_wtime_num_total{%(queriesSelector)s}',
            rangeFunction: 'irate',
            legendCustomTemplate: '%(aggLegend)s - Total',
          },
        },
      },
      getLastErrorTimeouts: {
        name: 'getLastError write timeouts',
        description: 'Rate of getLastError write timeouts.',
        type: 'counter',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongod_metrics_get_last_error_wtimeouts_total{%(queriesSelector)s}',
            rangeFunction: 'irate',
            legendCustomTemplate: '%(aggLegend)s - Timeouts',
          },
        },
      },
      queryEfficiencyDoc: {
        name: 'Query efficiency - documents',
        description: 'Ratio of documents returned to scanned objects.',
        type: 'raw',
        unit: 'percentunit',
        sources: {
          percona_mongodb: {
            // Raw: a ratio of two counters' rates.
            expr: |||
              sum by (%(agg)s) (irate(mongodb_mongod_metrics_document_total{state="returned", %(queriesSelector)s}[%(interval)s]))
              /
              sum by (%(agg)s) (irate(mongodb_mongod_metrics_query_executor_total{state="scanned_objects", %(queriesSelector)s}[%(interval)s]))
            |||,
            legendCustomTemplate: '%(aggLegend)s - Document',
          },
        },
      },
      queryEfficiencyIndex: {
        name: 'Query efficiency - index',
        description: 'Ratio of index keys scanned to scanned objects.',
        type: 'raw',
        unit: 'percentunit',
        sources: {
          percona_mongodb: {
            // Raw: a ratio of two counters' rates.
            expr: |||
              sum by (%(agg)s) (irate(mongodb_mongod_metrics_query_executor_total{state="scanned", %(queriesSelector)s}[%(interval)s]))
              /
              sum by (%(agg)s) (irate(mongodb_mongod_metrics_query_executor_total{state="scanned_objects", %(queriesSelector)s}[%(interval)s]))
            |||,
            legendCustomTemplate: '%(aggLegend)s - Index',
          },
        },
      },
      getLastErrorWriteTime: {
        name: 'getLastError write time',
        description: 'Rate of getLastError write time.',
        type: 'counter',
        unit: 'ms',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongod_metrics_get_last_error_wtime_total_milliseconds{%(queriesSelector)s}',
            rangeFunction: 'irate',
            legendCustomTemplate: '%(aggLegend)s - Write wait time',
          },
        },
      },
      pageFaults: {
        name: 'Page faults',
        description: 'Rate of page faults. Series that stay at zero over the range are hidden.',
        type: 'raw',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: |||
              %(aggFunction)s by (%(agg)s) (
                irate(mongodb_extra_info_page_faults_total{%(queriesSelector)s}[%(interval)s])
              )
              and
              %(aggFunction)s by (%(agg)s) (
                increase(mongodb_extra_info_page_faults_total{%(queriesSelector)s}[$__range])
              ) > 0
            |||,
            legendCustomTemplate: '%(aggLegend)s - Faults',
          },
        },
      },
    },
  }
