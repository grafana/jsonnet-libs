function(this)
  local instanceAgg = std.join(',', this.groupLabels + this.instanceLabels);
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
        description: 'Health of the replica set member. 0 when any node in the replica set reports the member unhealthy.',
        type: 'raw',
        unit: 'short',
        aggLevel: 'group',
        sources: {
          percona_mongodb: {
            // Raw: the lowest of the reports on a member. Every node reports the health of each member of its replica set,
            // and no label marks a node's report on itself.
            expr: 'min by (%(agg)s) (mongodb_rs_members_health{%(queriesSelector)s})',
            aggKeepLabels: ['rs_nm', 'member_idx'],
          },
        },
      },
      secondaryReplicationLag: {
        name: 'Secondary replication lag',
        description: 'Replication lag in seconds that each SECONDARY member reports for itself.',
        type: 'gauge',
        unit: 's',
        sources: {
          percona_mongodb: {
            // Every node reports the lag of each secondary in its replica set. self="1" keeps a node's report on itself.
            expr: 'mongodb_mongod_replset_member_replication_lag{state="SECONDARY", self="1", %(queriesSelector)s}',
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
        description: 'Cursor timeouts per minute, averaged over the alert window.',
        type: 'counter',
        unit: 'short',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongod_metrics_cursor_timed_out_total{%(queriesSelector)s}',
            exprWrappers: [['', ' * 60']],
          },
        },
      },
      readQueueDelta: {
        name: 'Read queue delta',
        description: 'Change in reader queue depth over the alert window.',
        type: 'raw',
        unit: 'short',
        sources: {
          percona_mongodb: {
            // Raw: delta() of a gauge. The gauge type applies no range function.
            expr: 'delta(mongodb_mongod_global_lock_current_queue{type="reader", %(queriesSelector)s}[%(interval)s])',
          },
        },
      },
      writeQueueDelta: {
        name: 'Write queue delta',
        description: 'Change in writer queue depth over the alert window.',
        type: 'raw',
        unit: 'short',
        sources: {
          percona_mongodb: {
            // Raw: delta() of a gauge. The gauge type applies no range function.
            expr: 'delta(mongodb_mongod_global_lock_current_queue{type="writer", %(queriesSelector)s}[%(interval)s])',
          },
        },
      },
      replicationHeadroom: {
        name: 'Replication headroom',
        description: 'The oplog window of a replica set less the time its furthest-behind secondary is behind the primary.',
        type: 'raw',
        unit: 's',
        aggLevel: 'group',
        sources: {
          percona_mongodb: {
            // Raw: subtracts each node's view of the lag from its oplog window, then joins the node to its replica set through the node's state series.
            // The oplog timestamps are in seconds and the members' optime dates in milliseconds.
            expr: |||
              %%(aggFunction)s by (%%(agg)s) (
                (
                  (mongodb_mongod_replset_oplog_head_timestamp{%%(queriesSelector)s} - mongodb_mongod_replset_oplog_tail_timestamp{%%(queriesSelector)s})
                  - on (%(instanceAgg)s) (
                    avg by (%(instanceAgg)s) (mongodb_rs_members_optimeDate{member_state="PRIMARY", %%(queriesSelector)s})
                    - min by (%(instanceAgg)s) (mongodb_rs_members_optimeDate{member_state="SECONDARY", %%(queriesSelector)s})
                  ) / 1000
                )
                * on (%(instanceAgg)s) group_left (set)
                group by (%(instanceAgg)s, set) (mongodb_mongod_replset_my_state{%%(queriesSelector)s})
              )
            ||| % { instanceAgg: instanceAgg },
            aggKeepLabels: ['set'],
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
            // Raw: a ratio of two sums.
            expr: |||
              100 * sum by (%(agg)s) (mongodb_connections{state="current", %(queriesSelector)s})
              / sum by (%(agg)s) (mongodb_connections{state=~"current|available", %(queriesSelector)s})
            |||,
          },
        },
      },
    },
  }
