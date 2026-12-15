function(this)
  {
    filteringSelector: this.filteringSelector,
    groupLabels: this.groupLabels,
    instanceLabels: this.instanceLabels,
    enableLokiLogs: this.enableLokiLogs,

    aggLevel: 'group',
    aggFunction: 'avg',
    discoveryMetric: {
      percona_mongodb: 'mongodb_up',
    },
    signals: {
      totalInstances: {
        name: 'Total instances',
        description: 'Total number of MongoDB instances.',
        type: 'gauge',
        unit: 'short',
        aggFunction: 'count',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_up{%(queriesSelector)s}',
          },
        },
      },
      instancesUp: {
        name: 'Instances up',
        description: 'Number of MongoDB instances that are up.',
        type: 'raw',
        unit: 'short',
        aggFunction: 'count',
        sources: {
          percona_mongodb: {
            expr: '%(aggFunction)s by (%(agg)s) (mongodb_up{%(queriesSelector)s} == 1)',
          },
        },
      },
      instancesDown: {
        name: 'Instances down',
        description: 'Number of MongoDB instances that are down.',
        type: 'raw',
        unit: 'short',
        aggFunction: 'count',
        sources: {
          percona_mongodb: {
            expr: '%(aggFunction)s by (%(agg)s) (mongodb_up{%(queriesSelector)s} == 0)',
          },
        },
      },
      totalConnections: {
        name: 'Total connections',
        description: 'Total current connections across all instances.',
        type: 'gauge',
        unit: 'short',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_connections{state="current", %(queriesSelector)s}',
          },
        },
      },
      totalOps: {
        name: 'Total operations',
        description: 'Total operations per second across all instances.',
        type: 'counter',
        unit: 'ops',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_op_counters_total{type!="command", %(queriesSelector)s}',
            rangeFunction: 'irate',
          },
        },
      },
      maxReplicationLag: {
        name: 'Max replication lag',
        description: 'Maximum replication lag across all secondaries.',
        type: 'gauge',
        unit: 's',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongod_replset_member_replication_lag{self="1", %(queriesSelector)s}',
          },
        },
      },
      // Per-instance signals for timeSeries
      connectionsByInstance: {
        name: 'Connections',
        description: 'Current connections per instance.',
        type: 'gauge',
        unit: 'short',
        aggLevel: 'instance',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_connections{state="current", %(queriesSelector)s}',
            legendCustomTemplate: '%(aggLegend)s',
          },
        },
      },
      opsByInstance: {
        name: 'Operations',
        description: 'Operations per second per instance.',
        type: 'counter',
        unit: 'ops',
        aggLevel: 'instance',
        aggFunction: 'sum',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_op_counters_total{type!="command", %(queriesSelector)s}',
            rangeFunction: 'irate',
            legendCustomTemplate: '%(aggLegend)s',
          },
        },
      },
      replicationLagByInstance: {
        name: 'Replication lag',
        description: 'Replication lag of each secondary. A primary has no series.',
        type: 'gauge',
        unit: 's',
        aggLevel: 'instance',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            // Every node reports the lag of each secondary in its replica set. self="1" keeps a node's report on itself.
            expr: 'mongodb_mongod_replset_member_replication_lag{self="1", %(queriesSelector)s}',
            legendCustomTemplate: '%(aggLegend)s',
          },
        },
      },
      replicaSetStateByInstance: {
        name: 'Replica set state',
        description: 'Replica set state per instance over time.',
        type: 'gauge',
        unit: 'short',
        aggLevel: 'instance',
        aggFunction: 'max',
        sources: {
          percona_mongodb: {
            expr: 'mongodb_mongod_replset_my_state{%(queriesSelector)s}',
            legendCustomTemplate: '%(aggLegend)s',
          },
        },
      },
    },
  }
