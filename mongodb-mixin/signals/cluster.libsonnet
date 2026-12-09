function(this)
  {
    local instanceAgg = std.join(',', this.groupLabels + this.instanceLabels),
    local instanceLegend = std.join(' ', ['{{' + label + '}}' for label in this.instanceLabels[std.length(this.instanceLabels) - 1:]]),

    filteringSelector: this.filteringSelector,
    groupLabels: this.groupLabels,
    instanceLabels: [],
    enableLokiLogs: this.enableLokiLogs,

    aggLevel: 'group',
    aggFunction: 'avg',
    discoveryMetric: {
      percona_mongodb: 'mongodb_mongos_sharding_shards_total',
    },
    signals: {
      // Sharding overview
      shardsTotal: {
        name: 'Total shards',
        description: 'Total number of shards.',
        type: 'gauge',
        unit: 'short',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongos_sharding_shards_total{%(queriesSelector)s}',
            legendCustomTemplate: 'Shards',
          },
        },
      },
      shardedDbs: {
        name: 'Sharded DBs',
        description: 'Number of sharded databases.',
        type: 'gauge',
        unit: 'short',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongos_sharding_databases_total{type="partitioned", %(queriesSelector)s}',
            legendCustomTemplate: 'Sharded DBs',
          },
        },
      },
      unshardedDbs: {
        name: 'Unsharded DBs',
        description: 'Number of unsharded databases.',
        type: 'gauge',
        unit: 'short',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongos_sharding_databases_total{type="unpartitioned", %(queriesSelector)s}',
            legendCustomTemplate: 'Unsharded DBs',
          },
        },
      },
      drainingShards: {
        name: 'Draining shards',
        description: 'Number of shards currently being drained.',
        type: 'gauge',
        unit: 'short',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongos_sharding_shards_draining_total{%(queriesSelector)s}',
            legendCustomTemplate: 'Draining shards',
          },
        },
      },
      shardedCollections: {
        name: 'Sharded collections',
        description: 'Total number of sharded collections.',
        type: 'gauge',
        unit: 'short',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongos_sharding_collections_total{%(queriesSelector)s}',
            legendCustomTemplate: 'Sharded collections',
          },
        },
      },
      chunksTotal: {
        name: 'Chunks',
        description: 'Total number of chunks.',
        type: 'gauge',
        unit: 'short',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongos_sharding_chunks_total{%(queriesSelector)s}',
            legendCustomTemplate: 'Chunks',
          },
        },
      },
      balancerEnabled: {
        name: 'Balancer enabled',
        description: 'Whether the balancer is enabled.',
        type: 'gauge',
        unit: 'short',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongos_sharding_balancer_enabled{%(queriesSelector)s}',
            legendCustomTemplate: 'Cluster balanced',
          },
        },
      },
      balancerRunning: {
        name: 'Balancer running',
        description: 'Whether the balancer is currently running.',
        type: 'gauge',
        unit: 'short',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongos_sharding_chunks_is_balancer_running{%(queriesSelector)s}',
            legendCustomTemplate: 'Balancer running',
          },
        },
      },
      collectionsInShards: {
        name: 'Collections in shards',
        description: 'Number of collections per shard.',
        type: 'gauge',
        unit: 'short',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongos_db_collections_total{db!~"admin|config", %(queriesSelector)s}',
            aggKeepLabels: ['db', 'shard'],
            legendCustomTemplate: '{{db}} | {{shard}}',
          },
        },
      },
      collectionSizeInShards: {
        name: 'Collection size in shards',
        description: 'Size of collections per shard.',
        type: 'gauge',
        unit: 'bytes',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongos_db_data_size_bytes{db!~"admin|config", %(queriesSelector)s}',
            aggKeepLabels: ['db', 'shard'],
          },
        },
      },
      // QPS by service type
      shardServicesQps: {
        name: 'Shard services QPS',
        description: 'Queries per second for shard services.',
        type: 'counter',
        unit: 'ops',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_op_counters_total{cl_role="shardsvr", rs_nm=~"$shard", type!="command", %(queriesSelector)s}',
            rangeFunction: 'irate',
            aggKeepLabels: ['rs_nm'],
            legendCustomTemplate: '{{rs_nm}}',
          },
        },
      },
      configServicesQps: {
        name: 'Config services QPS',
        description: 'Queries per second for config services.',
        type: 'counter',
        unit: 'ops',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_op_counters_total{cl_role="configsvr", type!="command", %(queriesSelector)s}',
            rangeFunction: 'irate',
            aggKeepLabels: this.instanceLabels,
            legendCustomTemplate: instanceLegend,
          },
        },
      },
      mongosServicesQps: {
        name: 'Mongos services QPS',
        description: 'Queries per second for mongos services.',
        type: 'counter',
        unit: 'ops',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_op_counters_total{cl_role="mongos", type!="command", %(queriesSelector)s}',
            rangeFunction: 'irate',
            aggKeepLabels: this.instanceLabels,
            legendCustomTemplate: instanceLegend,
          },
        },
      },
      // Chunks
      shardChunks: {
        name: 'Number of chunks per shard',
        description: 'Number of chunks per shard.',
        type: 'gauge',
        unit: 'short',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongos_sharding_shard_chunks_total{db!~"admin|config", %(queriesSelector)s}',
            aggKeepLabels: ['shard', 'db'],
            legendCustomTemplate: '{{shard}}',
          },
        },
      },
      shardChunksDynamic: {
        name: 'Chunk count change rate',
        description: 'Rate of change in chunk counts.',
        type: 'raw',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: 'irate(mongodb_mongos_sharding_shard_chunks_total{%(queriesSelector)s}[%(interval)s])',
            legendCustomTemplate: '{{shard}}',
          },
        },
      },
      chunkSplitEvents: {
        name: 'Chunk split events',
        description: 'Rate of chunk split events.',
        type: 'raw',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: 'irate(mongodb_mongos_sharding_changelog_10min_total{event=~".*split.*", %(queriesSelector)s}[%(interval)s])',
            legendCustomTemplate: '{{event}}',
          },
        },
      },
      chunkMoveEvents: {
        name: 'Chunk move events',
        description: 'Rate of chunk move events.',
        type: 'raw',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: 'irate(mongodb_mongos_sharding_changelog_10min_total{event=~".*moveChunk.*", %(queriesSelector)s}[%(interval)s])',
            legendCustomTemplate: '{{event}}',
          },
        },
      },
      // Indexes
      indexesPerShard: {
        name: 'Number of indexes per shard',
        description: 'Number of indexes per shard and database.',
        type: 'gauge',
        unit: 'short',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongos_db_indexes_total{db!~"admin|config", %(queriesSelector)s}',
            aggKeepLabels: ['db', 'shard'],
            legendCustomTemplate: '{{db}} | {{shard}}',
          },
        },
      },
      indexesDynamic: {
        name: 'Index count change rate',
        description: 'Rate of change in index counts.',
        type: 'raw',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            expr: 'irate(mongodb_mongos_db_indexes_total{db!~"admin|config", %(queriesSelector)s}[%(interval)s])',
            legendCustomTemplate: '{{shard}}-{{db}}',
          },
        },
      },
      indexSizePerShard: {
        name: 'Size of indexes per shard',
        description: 'Size of indexes per shard and database.',
        type: 'gauge',
        unit: 'bytes',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongos_db_index_size_bytes{db!~"admin|config", %(queriesSelector)s}',
            aggKeepLabels: ['db', 'shard'],
            legendCustomTemplate: '{{db}} | {{shard}}',
          },
        },
      },
      indexSizeDynamic: {
        name: 'Index size change rate',
        description: 'Rate of change in index sizes.',
        type: 'raw',
        unit: 'Bps',
        sources: {
          percona_mongodb: {
            expr: 'rate(mongodb_mongos_db_index_size_bytes{db!~"admin|config", %(queriesSelector)s}[%(interval)s])',
            legendCustomTemplate: '{{shard}}-{{db}}',
          },
        },
      },
      // Connections
      connectionsCurrent: {
        name: 'Current connections',
        description: 'Current number of connections per instance.',
        type: 'raw',
        unit: 'short',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            expr: '%(aggFunction)s by (%(agg)s) (max_over_time(mongodb_connections{state="current", %(queriesSelector)s}[%(interval)s]))',
            aggKeepLabels: this.instanceLabels,
            legendCustomTemplate: instanceLegend,
          },
        },
      },
      connectionsAvailable: {
        name: 'Available connections',
        description: 'Available connections per instance.',
        type: 'raw',
        unit: 'short',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            expr: '%(aggFunction)s by (%(agg)s) (max_over_time(mongodb_connections{state="available", %(queriesSelector)s}[%(interval)s]))',
            aggKeepLabels: this.instanceLabels,
            legendCustomTemplate: instanceLegend,
          },
        },
      },
      connectionsPerShard: {
        name: 'Connections per shard',
        description: 'Current connections aggregated per shard.',
        type: 'raw',
        unit: 'short',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            // Raw: joins each node to its replica set through the node's state series.
            expr: |||
              %%(aggFunction)s by (%%(agg)s) (
                avg by (%(instanceAgg)s) (mongodb_connections{state="current", %%(queriesSelector)s})
                * on (%(instanceAgg)s) group_right
                mongodb_mongod_replset_my_state{%%(queriesSelector)s}
                / mongodb_mongod_replset_my_state{%%(queriesSelector)s}
              )
            ||| % { instanceAgg: instanceAgg },
            aggKeepLabels: ['set'],
            legendCustomTemplate: '{{set}}',
          },
        },
      },
      // Operations
      opsPerShard: {
        name: 'Operations per shard',
        description: 'Operations per second aggregated by shard.',
        type: 'raw',
        unit: 'ops',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            // Raw: joins each node to its replica set through the node's state series.
            expr: |||
              %%(aggFunction)s by (%%(agg)s) (
                sum by (%(instanceAgg)s) (irate(mongodb_op_counters_total{type!="command", %%(queriesSelector)s}[%%(interval)s]))
                * on (%(instanceAgg)s) group_right
                mongodb_mongod_replset_my_state{%%(queriesSelector)s}
                / mongodb_mongod_replset_my_state{%%(queriesSelector)s}
              )
            ||| % { instanceAgg: instanceAgg },
            aggKeepLabels: ['set'],
            legendCustomTemplate: '{{set}}',
          },
        },
      },
      opsByType: {
        name: 'Operations by type',
        description: 'Operations per second by type across the cluster.',
        type: 'counter',
        unit: 'ops',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_op_counters_total{type!="command", %(queriesSelector)s}',
            rangeFunction: 'irate',
            aggKeepLabels: ['type'],
            legendCustomTemplate: '{{type}}',
          },
        },
      },
      opsByServiceName: {
        name: 'Operations by instance',
        description: 'Operations per second by type for the selected instance. Series that stay at zero over the range are hidden.',
        type: 'raw',
        unit: 'ops',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            expr: |||
              %(aggFunction)s by (%(agg)s) (
                irate(mongodb_op_counters_total{type!="command", service_name=~"$service_name", %(queriesSelector)s}[%(interval)s])
              )
              and
              %(aggFunction)s by (%(agg)s) (
                increase(mongodb_op_counters_total{type!="command", service_name=~"$service_name", %(queriesSelector)s}[$__range])
              ) > 0
            |||,
            aggKeepLabels: ['type'],
            legendCustomTemplate: '{{type}}',
          },
        },
      },
      // Cursors
      cursorsPerShard: {
        name: 'Cursors per shard',
        description: 'Total cursors aggregated by shard.',
        type: 'raw',
        unit: 'short',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            // Raw: joins each node to its replica set through the node's state series.
            expr: |||
              %%(aggFunction)s by (%%(agg)s) (
                sum by (%(instanceAgg)s) (mongodb_mongod_metrics_cursor_open{state="total", %%(queriesSelector)s})
                * on (%(instanceAgg)s) group_right
                mongodb_mongod_replset_my_state{%%(queriesSelector)s}
                / mongodb_mongod_replset_my_state{%%(queriesSelector)s}
              )
            ||| % { instanceAgg: instanceAgg },
            aggKeepLabels: ['set'],
            legendCustomTemplate: '{{set}}',
          },
        },
      },
      cursorsTotal: {
        name: 'MongoDB cursors',
        description: 'Total number of open cursors across the cluster.',
        type: 'raw',
        unit: 'short',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            expr: '%(aggFunction)s by (%(agg)s) (max_over_time(mongodb_mongod_metrics_cursor_open{state="total", %(queriesSelector)s}[%(interval)s]))',
            legendCustomTemplate: 'Cursors',
          },
        },
      },
      cursorsByInstance: {
        name: 'Cursors by instance',
        description: 'Total cursors per instance.',
        type: 'raw',
        unit: 'short',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            expr: '%(aggFunction)s by (%(agg)s) (max_over_time(mongodb_mongod_metrics_cursor_open{state="total", %(queriesSelector)s}[%(interval)s]))',
            aggKeepLabels: this.instanceLabels,
            legendCustomTemplate: instanceLegend,
          },
        },
      },
      // Replication at cluster level
      replicationLagBySet: {
        name: 'Replication lag by set',
        description: 'Maximum replication lag per replica set.',
        type: 'raw',
        unit: 's',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            expr: '%(aggFunction)s by (%(agg)s) (max_over_time(mongodb_mongod_replset_member_replication_lag{%(queriesSelector)s}[%(interval)s]) > 0)',
            aggKeepLabels: ['set'],
            legendCustomTemplate: '{{set}}',
          },
        },
      },
      oplogRangeBySet: {
        name: 'Oplog window by set',
        description: 'Oplog time window per replica set.',
        type: 'raw',
        unit: 's',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            // Raw: joins each node to its replica set through the node's state series.
            expr: |||
              %%(aggFunction)s by (%%(agg)s) (
                max by (%(instanceAgg)s) (mongodb_mongod_replset_oplog_head_timestamp{%%(queriesSelector)s} - mongodb_mongod_replset_oplog_tail_timestamp{%%(queriesSelector)s})
                * on (%(instanceAgg)s) group_right
                mongodb_mongod_replset_my_state{%%(queriesSelector)s}
                / mongodb_mongod_replset_my_state{%%(queriesSelector)s}
              )
            ||| % { instanceAgg: instanceAgg },
            aggKeepLabels: ['set'],
            legendCustomTemplate: '{{set}}',
          },
        },
      },
    },
  }
