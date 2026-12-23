function(this)
  {
    local instanceAgg = std.join(',', this.groupLabels + this.instanceLabels),
    // Every node label but the last: the labels a node shares with others, service_name by default.
    local sharedNodeLabels = this.instanceLabels[:std.length(this.instanceLabels) - 1],
    local sharedNodeSelector = std.join('', ['%s=~"$%s", ' % [label, label] for label in sharedNodeLabels]),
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
        description: 'Number of databases with at least one sharded collection.',
        type: 'raw',
        unit: 'short',
        sources: {
          percona_mongodb: {
            // mongodb_mongos_sharding_databases_total{type="partitioned"} counts config.databases documents with partitioned set, which MongoDB 6.0 and later leave false.
            expr: |||
              count by (%(agg)s) (
                count by (%(agg)s, database) (mongodb_shards_collection_chunks_count{database!="config", %(queriesSelector)s})
              )
            |||,
            legendCustomTemplate: 'Sharded DBs',
          },
        },
      },
      unshardedDbs: {
        name: 'Unsharded DBs',
        description: 'Number of databases with no sharded collection.',
        type: 'raw',
        unit: 'short',
        sources: {
          percona_mongodb: {
            // Counts the databases mongos reports sizes for, less the sharded ones. mongodb_mongos_sharding_databases_total reads 0 for both of its types on MongoDB 8.0, so it only supplies the zero for a cluster with no such database.
            expr: |||
              clamp_min(
                (
                  count by (%(agg)s) (
                    count by (%(agg)s, db) (mongodb_mongos_db_data_size_bytes{db!~"admin|config", %(queriesSelector)s})
                  )
                  or
                  max by (%(agg)s) (mongodb_mongos_sharding_databases_total{type="partitioned", %(queriesSelector)s}) * 0
                )
                - (
                  count by (%(agg)s) (
                    count by (%(agg)s, database) (mongodb_shards_collection_chunks_count{database!="config", %(queriesSelector)s})
                  )
                  or
                  max by (%(agg)s) (mongodb_mongos_sharding_databases_total{type="partitioned", %(queriesSelector)s}) * 0
                ),
                0
              )
            |||,
            legendCustomTemplate: 'Unsharded DBs',
          },
        },
      },
      drainingShards: {
        name: 'Draining shards',
        description: 'Number of shards being drained.',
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
        description: 'Number of sharded collections, without those in the config database.',
        type: 'raw',
        unit: 'short',
        sources: {
          percona_mongodb: {
            // mongodb_mongos_sharding_collections_total counts config.collections documents with dropped set to false, a field MongoDB 5.0 and later do not write.
            expr: |||
              count by (%(agg)s) (
                count by (%(agg)s, database, collection) (mongodb_shards_collection_chunks_count{database!="config", %(queriesSelector)s})
              )
            |||,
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
        description: 'Change in the chunk count of each shard per second. Negative while chunks leave a shard.',
        type: 'raw',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            // A chunk count goes down as well as up. irate() would read a fall as a counter reset.
            expr: 'deriv(mongodb_mongos_sharding_shard_chunks_total{%(queriesSelector)s}[%(interval)s])',
            legendCustomTemplate: '{{shard}}',
          },
        },
      },
      chunkSplitEvents: {
        name: 'Chunk split events',
        description: 'Chunk split events in the last 10 minutes, by event type.',
        type: 'gauge',
        aggFunction: 'sum',
        unit: 'short',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongos_sharding_changelog_10min_total{event=~".*split.*", %(queriesSelector)s}',
            aggKeepLabels: ['event'],
            legendCustomTemplate: '{{event}}',
          },
        },
      },
      chunkMoveEvents: {
        name: 'Chunk move events',
        description: 'Chunk move events in the last 10 minutes, by event type.',
        type: 'gauge',
        aggFunction: 'sum',
        unit: 'short',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongos_sharding_changelog_10min_total{event=~".*moveChunk.*", %(queriesSelector)s}',
            aggKeepLabels: ['event'],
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
        description: 'Change in the index count of each database per second. Negative while indexes are dropped.',
        type: 'raw',
        unit: 'ops',
        sources: {
          percona_mongodb: {
            // An index count goes down as well as up. irate() would read a fall as a counter reset.
            expr: 'deriv(mongodb_mongos_db_indexes_total{db!~"admin|config", %(queriesSelector)s}[%(interval)s])',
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
        description: 'Change in the index size of each database per second. Negative while indexes shrink.',
        type: 'raw',
        unit: 'Bps',
        sources: {
          percona_mongodb: {
            // An index size goes down as well as up. rate() would read a fall as a counter reset.
            expr: 'deriv(mongodb_mongos_db_index_size_bytes{db!~"admin|config", %(queriesSelector)s}[%(interval)s])',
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
        description: 'Connections each node can still accept before it reaches its limit.',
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
                * on (%(instanceAgg)s) group_left (set)
                group by (%(instanceAgg)s, set) (mongodb_mongod_replset_my_state{%%(queriesSelector)s})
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
                * on (%(instanceAgg)s) group_left (set)
                group by (%(instanceAgg)s, set) (mongodb_mongod_replset_my_state{%%(queriesSelector)s})
              )
            ||| % { instanceAgg: instanceAgg },
            aggKeepLabels: ['set'],
            legendCustomTemplate: '{{set}}',
          },
        },
      },
      opsByType: {
        name: 'Operations by type',
        description: 'Operations per second by type.',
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
        description: 'Operations per second for selected instance.',
        type: 'raw',
        unit: 'ops',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            expr: |||
              %%(aggFunction)s by (%%(agg)s) (
                irate(mongodb_op_counters_total{type!="command", %(sharedNodeSelector)s%%(queriesSelector)s}[%%(interval)s])
              )
              and
              %%(aggFunction)s by (%%(agg)s) (
                increase(mongodb_op_counters_total{type!="command", %(sharedNodeSelector)s%%(queriesSelector)s}[$__range])
              ) > 0
            ||| % { sharedNodeSelector: sharedNodeSelector },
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
                * on (%(instanceAgg)s) group_left (set)
                group by (%(instanceAgg)s, set) (mongodb_mongod_replset_my_state{%%(queriesSelector)s})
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
        description: 'Cursors per instance.',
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
            expr: '%(aggFunction)s by (%(agg)s) (max_over_time(mongodb_mongod_replset_member_replication_lag{self="1", %(queriesSelector)s}[%(interval)s]) > 0)',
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
                * on (%(instanceAgg)s) group_left (set)
                group by (%(instanceAgg)s, set) (mongodb_mongod_replset_my_state{%%(queriesSelector)s})
              )
            ||| % { instanceAgg: instanceAgg },
            aggKeepLabels: ['set'],
            legendCustomTemplate: '{{set}}',
          },
        },
      },
    },
  }
