local g = import '../g.libsonnet';
local commonlib = import 'common-lib/common/main.libsonnet';

{
  new(this): {
    local signals = this.signals,
    local tsPanel = g.panel.timeSeries,
    local withTableLegend =
      tsPanel.options.legend.withPlacement('right')
      + tsPanel.options.legend.withDisplayMode('table')
      + tsPanel.options.legend.withCalcs(['lastNotNull', 'min', 'mean', 'max']),
    // For low-cardinality panels (a handful of series): keep the table columns but place them below the graph.
    local withBottomTableLegend =
      tsPanel.options.legend.withPlacement('bottom')
      + tsPanel.options.legend.withDisplayMode('table')
      + tsPanel.options.legend.withCalcs(['lastNotNull', 'min', 'mean', 'max']),
    local withStacking = tsPanel.fieldConfig.defaults.custom.stacking.withMode('normal'),

    local shardTableColumns(valueName) =
      g.panel.table.queryOptions.withTransformations([
        {
          id: 'organize',
          options: {
            excludeByName: { Time: true },
            renameByName: { shard: 'Shard', db: 'Database', Value: valueName },
          },
        },
      ]),

    // Sharding overview stats
    clusterShardsTotal:
      signals.cluster.shardsTotal.asStat('Total shards')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Total number of shards.')
      + g.panel.stat.standardOptions.withUnit('short')
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull'])
      + g.panel.stat.options.withGraphMode('none'),

    clusterShardedDbs:
      signals.cluster.shardedDbs.asStat('Sharded DBs')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Number of databases with at least one sharded collection.')
      + g.panel.stat.standardOptions.withNoValue('0')
      + g.panel.stat.standardOptions.withUnit('short')
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull'])
      + g.panel.stat.options.withGraphMode('none'),

    clusterUnshardedDbs:
      signals.cluster.unshardedDbs.asStat('Unsharded DBs')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Number of databases with no sharded collection.')
      + g.panel.stat.standardOptions.withUnit('short')
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull'])
      + g.panel.stat.options.withGraphMode('none'),

    clusterDrainingShards:
      signals.cluster.drainingShards.asStat('Draining shards')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Number of shards being drained.')
      + g.panel.stat.standardOptions.withUnit('short')
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull'])
      + g.panel.stat.options.withGraphMode('none'),

    clusterShardedCollections:
      signals.cluster.shardedCollections.asStat('Sharded collections')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Number of sharded collections, without those in the config database.')
      + g.panel.stat.standardOptions.withNoValue('0')
      + g.panel.stat.standardOptions.withUnit('short')
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull'])
      + g.panel.stat.options.withGraphMode('none'),

    clusterChunksTotal:
      signals.cluster.chunksTotal.asStat('Chunks')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Total number of chunks.')
      + g.panel.stat.standardOptions.withUnit('short')
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull'])
      + g.panel.stat.options.withGraphMode('none'),

    clusterBalancerEnabled:
      signals.cluster.balancerEnabled.asStat('Balancer enabled')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Whether the balancer is enabled.')
      + g.panel.stat.standardOptions.withUnit('short')
      + g.panel.stat.standardOptions.withMappings([
        g.panel.stat.standardOptions.mapping.ValueMap.withType()
        + g.panel.stat.standardOptions.mapping.ValueMap.withOptions({
          '0': { index: 0, text: 'Disabled', color: 'red' },
          '1': { index: 1, text: 'Enabled', color: 'green' },
        }),
      ])
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull'])
      + g.panel.stat.options.withGraphMode('none'),

    clusterBalancerRunning:
      signals.cluster.balancerRunning.asStat('Balancer running')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Whether the balancer is currently running.')
      + g.panel.stat.standardOptions.withUnit('short')
      + g.panel.stat.standardOptions.withMappings([
        g.panel.stat.standardOptions.mapping.ValueMap.withType()
        + g.panel.stat.standardOptions.mapping.ValueMap.withOptions({
          '0': { index: 0, text: 'Idle', color: 'green' },
          '1': { index: 1, text: 'Running', color: 'blue' },
        }),
      ])
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull'])
      + g.panel.stat.options.withGraphMode('none'),

    // Tables
    clusterCollectionsInShardsTable:
      signals.cluster.collectionsInShards.asTable('Number of collections in shards', format='table')
      + commonlib.panels.generic.table.base.stylize()
      + g.panel.table.panelOptions.withDescription('Number of collections per shard and database.')
      + g.panel.table.standardOptions.withUnit('short')
      + shardTableColumns('Collections'),

    clusterCollectionSizeInShardsTable:
      signals.cluster.collectionSizeInShards.asTable('Size of collections in shards', format='table')
      + commonlib.panels.generic.table.base.stylize()
      + g.panel.table.panelOptions.withDescription('Size of collections per shard and database.')
      + g.panel.table.standardOptions.withUnit('bytes')
      + shardTableColumns('Collection size'),

    // QPS by service type
    clusterShardServicesQps:
      signals.cluster.shardServicesQps.asTimeSeries('Shard services QPS - $shard')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Queries per second for shard services.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + withBottomTableLegend
      + g.panel.timeSeries.standardOptions.withUnit('ops')
      + g.panel.timeSeries.panelOptions.withRepeat('shard'),

    clusterConfigServicesQps:
      signals.cluster.configServicesQps.asTimeSeries('Config services QPS')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Queries per second for config services.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + withTableLegend
      + g.panel.timeSeries.standardOptions.withUnit('ops'),

    clusterMongosServicesQps:
      signals.cluster.mongosServicesQps.asTimeSeries('Mongos services QPS')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Queries per second for mongos services.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + withTableLegend
      + g.panel.timeSeries.standardOptions.withUnit('ops'),

    // Chunks
    clusterChunksInShardsTable:
      signals.cluster.shardChunks.asTable('Number of chunks per shard', format='table')
      + commonlib.panels.generic.table.base.stylize()
      + g.panel.table.panelOptions.withDescription('Chunks on each shard. A shard holding far more than the others points to an unbalanced collection.')
      + g.panel.table.standardOptions.withUnit('short')
      + shardTableColumns('Chunks'),

    clusterChunksDynamic:
      signals.cluster.shardChunksDynamic.asTimeSeries('Chunk count change rate')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Change in the chunk count of each shard per second. Negative while chunks leave a shard.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('short'),

    clusterChunkSplitEvents:
      signals.cluster.chunkSplitEvents.asTimeSeries('Chunk split events')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Chunk split events in the last 10 minutes, by event type.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('short'),

    clusterChunkMoveEvents:
      signals.cluster.chunkMoveEvents.asTimeSeries('Chunk move events')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Chunk move events in the last 10 minutes, by event type.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('short'),

    // Indexes
    clusterIndexesPerShardTable:
      signals.cluster.indexesPerShard.asTable('Number of indexes per shard', format='table')
      + commonlib.panels.generic.table.base.stylize()
      + g.panel.table.panelOptions.withDescription('Number of indexes per shard and database.')
      + g.panel.table.standardOptions.withUnit('short')
      + shardTableColumns('Indexes'),

    clusterIndexesDynamic:
      signals.cluster.indexesDynamic.asTimeSeries('Index count change rate')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Change in the index count of each database per second. Negative while indexes are dropped.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('short'),

    clusterIndexSizePerShardTable:
      signals.cluster.indexSizePerShard.asTable('Size of indexes per shard', format='table')
      + commonlib.panels.generic.table.base.stylize()
      + g.panel.table.panelOptions.withDescription('Size of indexes per shard and database.')
      + g.panel.table.standardOptions.withUnit('bytes')
      + shardTableColumns('Index size'),

    clusterIndexSizeDynamic:
      signals.cluster.indexSizeDynamic.asTimeSeries('Index size change rate')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Change in the index size of each database per second. Negative while indexes shrink.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('Bps'),

    // Connections
    clusterConnectionsCurrent:
      signals.cluster.connectionsCurrent.asTimeSeries('Current connections per instance')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Current number of connections per instance.')
      + withBottomTableLegend
      + g.panel.timeSeries.standardOptions.withUnit('short'),

    clusterConnectionsAvailable:
      signals.cluster.connectionsAvailable.asTimeSeries('Available connections per instance')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Connections each node can still accept before it reaches its limit.')
      + withBottomTableLegend
      + g.panel.timeSeries.standardOptions.withUnit('short'),

    clusterConnectionsPerShard:
      signals.cluster.connectionsPerShard.asTimeSeries('Current connections per shard')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Current connections aggregated per shard.')
      + g.panel.timeSeries.standardOptions.withUnit('short'),

    // Operations
    clusterOpsPerShard:
      signals.cluster.opsPerShard.asTimeSeries('Operations per shard')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Operations per second aggregated by shard.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('ops'),

    clusterOpsByType:
      signals.cluster.opsByType.asTimeSeries('Operations by type')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Operations per second by type.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + withStacking
      + g.panel.timeSeries.standardOptions.withUnit('ops'),

    clusterOpsByServiceName:
      signals.cluster.opsByServiceName.asTimeSeries('Operations $service_name')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Operations per second for selected instance.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('ops'),

    // Cursors
    clusterCursorsPerShard:
      signals.cluster.cursorsPerShard.asTimeSeries('Cursors per shard')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Total cursors aggregated by shard.')
      + g.panel.timeSeries.standardOptions.withUnit('short'),

    clusterCursorsTotal:
      signals.cluster.cursorsTotal.asStat('MongoDB cursors')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Total number of open cursors across the cluster.')
      + g.panel.stat.standardOptions.withUnit('short')
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull']),

    clusterCursorsByInstance:
      signals.cluster.cursorsByInstance.asTimeSeries('Cursors by instance')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Cursors per instance.')
      + withBottomTableLegend
      + g.panel.timeSeries.standardOptions.withUnit('short'),

    // Additional info
    clusterReplicationLagBySet:
      signals.cluster.replicationLagBySet.asTimeSeries('Replication lag by set')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Maximum replication lag per replica set.')
      + g.panel.timeSeries.standardOptions.withUnit('s'),

    clusterOplogRangeBySet:
      signals.cluster.oplogRangeBySet.asTimeSeries('Oplog window by set')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Oplog time window per replica set.')
      + g.panel.timeSeries.standardOptions.withUnit('s'),
  },
}
