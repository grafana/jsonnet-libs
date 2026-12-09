function(this)
  {
    filteringSelector: this.filteringSelector,
    groupLabels: this.groupLabels,
    instanceLabels: this.instanceLabels,
    enableLokiLogs: this.enableLokiLogs,

    aggLevel: 'instance',
    aggFunction: 'avg',
    discoveryMetric: {
      percona_mongodb: 'mongodb_mongod_replset_my_state',
    },
    signals: {
      // Overview signals
      replsetMembers: {
        name: 'Replica set members',
        description: 'Number of replica set members.',
        type: 'raw',
        unit: 'short',
        aggLevel: 'group',
        aggFunction: 'count',
        sources: {
          percona_mongodb: {
            expr: '%(aggFunction)s by (%(agg)s) (mongodb_mongod_replset_number_of_members{%(queriesSelector)s} or mongodb_mongod_replset_my_state{%(queriesSelector)s})',
            aggKeepLabels: ['set'],
            legendCustomTemplate: '{{set}}',
          },
        },
      },
      lastElection: {
        name: 'Last election',
        description: 'Time since last replica set election.',
        type: 'raw',
        unit: 's',
        aggLevel: 'group',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            expr: 'time() - %(aggFunction)s by (%(agg)s) (mongodb_mongod_replset_member_election_date{%(queriesSelector)s})',
            aggKeepLabels: ['set'],
            legendCustomTemplate: '{{set}}',
          },
        },
      },
      avgReplicationLag: {
        name: 'Average replica set lag',
        description: 'Average replication lag across secondary members.',
        type: 'raw',
        unit: 's',
        aggLevel: 'group',
        sources: {
          percona_mongodb: {
            expr: '%(aggFunction)s by (%(agg)s) (max_over_time(mongodb_mongod_replset_member_replication_lag{%(queriesSelector)s}[$__range]))',
            aggKeepLabels: ['set'],
            legendCustomTemplate: '{{set}}',
          },
        },
      },
      versionInfo: {
        name: 'MongoDB versions',
        description: 'MongoDB server version information.',
        type: 'gauge',
        unit: 'short',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_version_info{%(queriesSelector)s}',
            aggKeepLabels: ['mongodb'],
          },
        },
      },
      replsetStates: {
        name: 'Replica set states',
        description: 'Current state of each replica set member.',
        type: 'gauge',
        unit: 'short',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongod_replset_my_state{%(queriesSelector)s}',
            aggKeepLabels: ['set'],
            legendCustomTemplate: '%(aggLegend)s',
          },
        },
      },
      // Performance signals
      replicationLag: {
        name: 'Replication lag',
        description: 'Replication lag per secondary member.',
        type: 'raw',
        unit: 's',
        aggLevel: 'group',
        sources: {
          percona_mongodb: {
            expr: '%(aggFunction)s by (%(agg)s) (max_over_time(mongodb_mongod_replset_member_replication_lag{%(queriesSelector)s}[%(interval)s]))',
            aggKeepLabels: ['set', 'name'],
            legendCustomTemplate: '{{name}}',
          },
        },
      },
      replOpCountersRepl: {
        name: 'Replication operations',
        description: 'Replication operations per second. Series that stay at zero over the range are hidden.',
        type: 'raw',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: |||
              %(aggFunction)s by (%(agg)s) (
                irate(mongodb_op_counters_repl_total{%(queriesSelector)s}[%(interval)s])
              )
              and
              %(aggFunction)s by (%(agg)s) (
                increase(mongodb_op_counters_repl_total{%(queriesSelector)s}[$__range])
              ) > 0
            |||,
            aggKeepLabels: ['type'],
            legendCustomTemplate: '%(aggLegend)s - repl - {{type}}',
          },
        },
      },
      replOpCountersMongod: {
        name: 'Replication operations (mongod)',
        description: 'Replication operations per second from mongod counters. Series that stay at zero over the range are hidden.',
        type: 'raw',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: |||
              %(aggFunction)s by (%(agg)s) (
                irate(mongodb_mongod_op_counters_repl_total{%(queriesSelector)s}[%(interval)s])
              )
              and
              %(aggFunction)s by (%(agg)s) (
                increase(mongodb_mongod_op_counters_repl_total{%(queriesSelector)s}[$__range])
              ) > 0
            |||,
            aggKeepLabels: ['type'],
            legendCustomTemplate: '%(aggLegend)s - repl - {{type}}',
          },
        },
      },
      replOpCountersTotal: {
        name: 'Operations',
        description: 'Total operations per second. Series that stay at zero over the range are hidden.',
        type: 'raw',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: |||
              %(aggFunction)s by (%(agg)s) (
                irate(mongodb_op_counters_total{%(queriesSelector)s}[%(interval)s])
              )
              and
              %(aggFunction)s by (%(agg)s) (
                increase(mongodb_op_counters_total{%(queriesSelector)s}[$__range])
              ) > 0
            |||,
            aggKeepLabels: ['type'],
            legendCustomTemplate: '%(aggLegend)s - {{type}}',
          },
        },
      },
      elections: {
        name: 'Elections',
        description: 'Number of replica set elections.',
        type: 'raw',
        unit: 'short',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            expr: '%(aggFunction)s by (%(agg)s) (changes(mongodb_mongod_replset_member_election_date{%(queriesSelector)s}[%(interval)s]))',
            legendCustomTemplate: '%(aggLegend)s',
          },
        },
      },
      heartbeatTime: {
        name: 'Max heartbeat time',
        description: 'Time since last heartbeat from each member.',
        type: 'raw',
        unit: 's',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            expr: 'time() - %(aggFunction)s by (%(agg)s) (mongodb_mongod_replset_member_last_heartbeat{%(queriesSelector)s} > 0)',
            aggKeepLabels: ['name'],
            legendCustomTemplate: '%(aggLegend)s - {{name}}',
          },
        },
      },
      memberPing: {
        name: 'Max member ping time',
        description: 'Round-trip packet time in milliseconds to each member.',
        type: 'raw',
        unit: 'ms',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            expr: |||
              %(aggFunction)s by (%(agg)s) (
                mongodb_mongod_replset_member_ping_ms{%(queriesSelector)s}
                or
                label_replace(
                  label_replace(
                    mongodb_rs_members_pingMs{member_state!="", %(queriesSelector)s},
                    "state", "$1", "member_state", "(.*)"
                  ),
                  "name", "$1", "member_idx", "(.*)"
                )
              )
            |||,
            aggKeepLabels: ['name', 'state'],
            legendCustomTemplate: '%(aggLegend)s - {{name}} - {{state}}',
          },
        },
      },
      // Oplog signals
      oplogBufferCount: {
        name: 'Oplog buffered operations',
        description: 'Number of operations in the oplog buffer.',
        type: 'gauge',
        unit: 'short',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongod_metrics_repl_buffer_count{%(queriesSelector)s} or mongodb_ss_metrics_repl_buffer_apply_count{%(queriesSelector)s}',
            legendCustomTemplate: '%(aggLegend)s',
          },
        },
      },
      oplogGetmoreTime: {
        name: 'Oplog getmore time',
        description: 'Rate of time spent on oplog getmore operations.',
        type: 'counter',
        unit: 'ms',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongod_metrics_repl_network_getmores_total_milliseconds{%(queriesSelector)s}',
            rangeFunction: 'irate',
            legendCustomTemplate: '%(aggLegend)s',
          },
        },
      },
      oplogRecoveryNowToEnd: {
        name: 'Oplog now to end',
        description: 'Time from now to the tail of the oplog.',
        type: 'raw',
        unit: 's',
        sources: {
          percona_mongodb: {
            expr: 'time() - %(aggFunction)s by (%(agg)s) (mongodb_mongod_replset_oplog_tail_timestamp{%(queriesSelector)s})',
            legendCustomTemplate: '%(aggLegend)s - Now to end',
          },
        },
      },
      oplogRecoveryRange: {
        name: 'Oplog range',
        description: 'Time range covered by the oplog.',
        type: 'raw',
        unit: 's',
        sources: {
          percona_mongodb: {
            expr: '%(aggFunction)s by (%(agg)s) (mongodb_mongod_replset_oplog_head_timestamp{%(queriesSelector)s} - mongodb_mongod_replset_oplog_tail_timestamp{%(queriesSelector)s})',
            legendCustomTemplate: '%(aggLegend)s - Oplog range',
          },
        },
      },
      oplogProcessingBatchApply: {
        name: 'Batch apply time',
        description: 'Rate of time spent applying oplog batches.',
        type: 'counter',
        unit: 'ms',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongod_metrics_repl_apply_batches_total_milliseconds{%(queriesSelector)s}',
            rangeFunction: 'irate',
            legendCustomTemplate: '%(aggLegend)s - Batch apply',
          },
        },
      },
      oplogOpsBatchApply: {
        name: 'Batch apply ops',
        description: 'Rate of batch apply operations.',
        type: 'counter',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongod_metrics_repl_apply_ops_total{%(queriesSelector)s}',
            rangeFunction: 'irate',
            legendCustomTemplate: '%(aggLegend)s - Batch apply',
          },
        },
      },
    },
  }
