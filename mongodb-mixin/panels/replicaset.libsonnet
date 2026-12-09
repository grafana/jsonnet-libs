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

    // Replica set state value mappings
    local replicaSetStateMappings =
      g.panel.stat.standardOptions.mapping.ValueMap.withType()
      + g.panel.stat.standardOptions.mapping.ValueMap.withOptions({
        '0': { index: 0, text: 'STARTUP', color: 'yellow' },
        '1': { index: 1, text: 'PRIMARY (Healthy)', color: 'green' },
        '2': { index: 2, text: 'SECONDARY (Healthy)', color: 'blue' },
        '3': { index: 3, text: 'RECOVERING', color: 'orange' },
        '5': { index: 4, text: 'STARTUP2', color: 'yellow' },
        '6': { index: 5, text: 'UNKNOWN', color: 'red' },
        '7': { index: 6, text: 'ARBITER', color: 'purple' },
        '8': { index: 7, text: 'DOWN', color: 'red' },
        '9': { index: 8, text: 'ROLLBACK', color: 'orange' },
        '10': { index: 9, text: 'REMOVED', color: 'red' },
      }),

    replicasetMembers:
      signals.replicaset.replsetMembers.asStat('Replica set members')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Number of replica set members.')
      + g.panel.stat.standardOptions.withUnit('short')
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull'])
      + g.panel.stat.options.withGraphMode('none'),

    replicasetLastElection:
      signals.replicaset.lastElection.asStat('Replica set last election')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Time since the last replica set election.')
      + g.panel.stat.standardOptions.withUnit('s')
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull'])
      + g.panel.stat.options.withGraphMode('none'),

    replicasetAvgLag:
      signals.replicaset.avgReplicationLag.asStat('Average replica set lag')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Average replication lag across secondary members.')
      + g.panel.stat.standardOptions.withUnit('s')
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull'])
      + g.panel.stat.options.withGraphMode('none'),

    replicasetVersions:
      signals.replicaset.versionInfo.asTable('MongoDB versions', format='table')
      + commonlib.panels.generic.table.base.stylize()
      + g.panel.table.panelOptions.withDescription('MongoDB server version information.')
      + g.panel.table.standardOptions.withUnit('short')
      + g.panel.table.queryOptions.withTransformations([
        {
          id: 'organize',
          options: {
            excludeByName: { Time: true, Value: true, __name__: true, job: true },
            renameByName: { mongodb: 'Version', mongodb_cluster: 'Cluster', service_name: 'Service name', instance: 'Instance' },
            indexByName: { instance: 0, service_name: 1, mongodb_cluster: 2, mongodb: 3 },
          },
        },
      ]),

    replicasetStates:
      signals.replicaset.replsetStates.asStatusHistory('Replica set states')
      + commonlib.panels.generic.statusHistory.base.stylize()
      + g.panel.statusHistory.panelOptions.withDescription('Current state of each replica set member over time.')
      + g.panel.statusHistory.standardOptions.withMappings([replicaSetStateMappings])
      + g.panel.statusHistory.options.withShowValue('auto'),

    replicasetReplicationLag:
      signals.replicaset.replicationLag.asTimeSeries('Replication lag')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Replication lag per secondary member.')
      + withTableLegend
      + g.panel.timeSeries.standardOptions.withUnit('s'),

    replicasetOperations:
      signals.replicaset.replOpCountersMongod.asTimeSeries('Operations')
      + signals.replicaset.replOpCountersTotal.asPanelMixin()
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Operations per second.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('ops'),

    replicasetElections:
      signals.replicaset.elections.asTimeSeries('Elections')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Number of replica set elections.')
      + g.panel.timeSeries.standardOptions.withUnit('short'),

    replicasetHeartbeatTime:
      signals.replicaset.heartbeatTime.asTimeSeries('Max heartbeat time')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Time since last heartbeat from each member.')
      + g.panel.timeSeries.standardOptions.withUnit('s'),

    replicasetMemberPing:
      signals.replicaset.memberPing.asTimeSeries('Max member ping time')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Round-trip packet time to each member.')
      + withTableLegend
      + g.panel.timeSeries.standardOptions.withUnit('ms'),

    replicasetOplogBufferedOps:
      signals.replicaset.oplogBufferCount.asTimeSeries('Oplog buffered operations')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Number of operations in the oplog buffer.')
      + g.panel.timeSeries.standardOptions.withUnit('short'),

    replicasetOplogGetmoreTime:
      signals.replicaset.oplogGetmoreTime.asTimeSeries('Oplog getmore time')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Rate of time spent on oplog getmore operations.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('ms'),

    replicasetOplogRecoveryWindow:
      signals.replicaset.oplogRecoveryRange.asTimeSeries('Oplog recovery window')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Time span covered by the oplog, the window available for replication recovery.')
      + g.panel.timeSeries.standardOptions.withUnit('s'),

    replicasetOplogProcessingTime:
      signals.replicaset.oplogProcessingBatchApply.asTimeSeries('Oplog processing time')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Rate of time spent on oplog processing.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('ms'),

    replicasetOplogOperations:
      signals.replicaset.oplogOpsBatchApply.asTimeSeries('Oplog operations')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Rate of oplog operations.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('ops'),
  },
}
