function(this)
  {
    filteringSelector: this.filteringSelector,
    groupLabels: this.groupLabels,
    instanceLabels: this.instanceLabels,
    enableLokiLogs: this.enableLokiLogs,

    aggLevel: 'none',
    aggFunction: 'avg',
    discoveryMetric: {
      percona_mongodb: 'mongodb_up',
    },
    signals: {
      mongodbUp: {
        name: 'MongoDB up',
        description: 'Whether the MongoDB instance is up.',
        type: 'gauge',
        unit: 'short',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_up{%(queriesSelector)s}',
          },
        },
      },
      replicaMemberHealth: {
        name: 'Replica member health',
        description: 'Health of the replica set member.',
        type: 'gauge',
        unit: 'short',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongod_replset_member_health{%(queriesSelector)s}',
          },
        },
      },
      secondaryReplicationLag: {
        name: 'Secondary replication lag',
        description: 'Replication lag in seconds for SECONDARY members.',
        type: 'gauge',
        unit: 's',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongod_replset_member_replication_lag{state="SECONDARY", %(queriesSelector)s}',
          },
        },
      },
      cursorsOpenTotal: {
        name: 'Open cursors (total)',
        description: 'Number of open cursors with state=total on mongod.',
        type: 'gauge',
        unit: 'short',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongod_metrics_cursor_open{state="total", %(queriesSelector)s}',
          },
        },
      },
      cursorTimeouts: {
        name: 'Cursor timeouts',
        description: 'Cursor timeouts over the last 1 minute.',
        type: 'raw',
        unit: 'short',
        sources: {
          percona_mongodb: {
            expr: 'increase(mongodb_mongod_metrics_cursor_timed_out_total{%(queriesSelector)s}[1m])',
          },
        },
      },
      readQueueDelta: {
        name: 'Read queue delta',
        description: 'Change in reader queue depth over the last 1 minute.',
        type: 'raw',
        unit: 'short',
        sources: {
          percona_mongodb: {
            expr: 'delta(mongodb_mongod_global_lock_current_queue{type="reader", %(queriesSelector)s}[1m])',
          },
        },
      },
      writeQueueDelta: {
        name: 'Write queue delta',
        description: 'Change in writer queue depth over the last 1 minute.',
        type: 'raw',
        unit: 'short',
        sources: {
          percona_mongodb: {
            expr: 'delta(mongodb_mongod_global_lock_current_queue{type="writer", %(queriesSelector)s}[1m])',
          },
        },
      },
      replicationHeadroom: {
        name: 'Replication headroom',
        description: 'The oplog window less the time the secondaries are behind the primary.',
        type: 'raw',
        unit: 's',
        aggLevel: 'group',
        sources: {
          percona_mongodb: {
            expr: |||
              %(aggFunction)s by (%(agg)s) (mongodb_mongod_replset_oplog_tail_timestamp{%(queriesSelector)s} - mongodb_mongod_replset_oplog_head_timestamp{%(queriesSelector)s})
              - (
                %(aggFunction)s by (%(agg)s) (mongodb_mongod_replset_member_optime_date{state="PRIMARY", %(queriesSelector)s})
                - %(aggFunction)s by (%(agg)s) (mongodb_mongod_replset_member_optime_date{state="SECONDARY", %(queriesSelector)s})
              )
            |||,
          },
        },
      },
      connectionUtilization: {
        name: 'Connection utilization',
        description: 'Current connections as a percentage of current and available connections.',
        type: 'raw',
        unit: 'percent',
        aggLevel: 'instance',
        sources: {
          percona_mongodb: {
            expr: |||
              100 * sum by (%(agg)s) (mongodb_connections{state="current", %(queriesSelector)s})
              / sum by (%(agg)s) (mongodb_connections{state=~"current|available", %(queriesSelector)s})
            |||,
          },
        },
      },
      virtualMemoryRatio: {
        name: 'Virtual to mapped memory ratio',
        description: 'Virtual memory divided by mapped memory.',
        type: 'raw',
        unit: 'none',
        aggLevel: 'instance',
        sources: {
          percona_mongodb: {
            expr: |||
              sum by (%(agg)s) (mongodb_memory{type="virtual", %(queriesSelector)s})
              / sum by (%(agg)s) (mongodb_memory{type="mapped", %(queriesSelector)s})
            |||,
          },
        },
      },
    },
  }
