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

    overviewTotalInstances:
      signals.overview.totalInstances.asStat('Total instances')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Total number of MongoDB instances.')
      + g.panel.stat.standardOptions.withUnit('short')
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull'])
      + g.panel.stat.options.withGraphMode('none'),

    overviewInstancesUp:
      signals.overview.instancesUp.asStat('Instances up')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Number of MongoDB instances that are up.')
      + g.panel.stat.standardOptions.withUnit('short')
      + g.panel.stat.standardOptions.color.withMode('thresholds')
      + g.panel.stat.standardOptions.thresholds.withSteps([
        g.panel.stat.standardOptions.threshold.step.withColor('green')
        + g.panel.stat.standardOptions.threshold.step.withValue(null),
      ])
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull'])
      + g.panel.stat.standardOptions.withNoValue('0')
      + g.panel.stat.options.withGraphMode('none'),

    overviewInstancesDown:
      signals.overview.instancesDown.asStat('Instances down')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Number of MongoDB instances that are down.')
      + g.panel.stat.standardOptions.withUnit('short')
      + g.panel.stat.standardOptions.color.withMode('thresholds')
      + g.panel.stat.standardOptions.thresholds.withSteps([
        g.panel.stat.standardOptions.threshold.step.withColor('green')
        + g.panel.stat.standardOptions.threshold.step.withValue(null),
        g.panel.stat.standardOptions.threshold.step.withColor('green')
        + g.panel.stat.standardOptions.threshold.step.withValue(0),
        g.panel.stat.standardOptions.threshold.step.withColor('red')
        + g.panel.stat.standardOptions.threshold.step.withValue(1),
      ])
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull'])
      + g.panel.stat.standardOptions.withNoValue('0')
      + g.panel.stat.options.withGraphMode('none'),

    overviewTotalConnections:
      signals.overview.totalConnections.asStat('Total connections')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Total current connections across all instances.')
      + g.panel.stat.standardOptions.withUnit('short')
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull'])
      + g.panel.stat.options.withGraphMode('none'),

    overviewTotalOps:
      signals.overview.totalOps.asStat('Total QPS')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Total operations per second across all instances.')
      + g.panel.stat.queryOptions.withInterval('2m')
      + g.panel.stat.standardOptions.withUnit('ops')
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull'])
      + g.panel.stat.options.withGraphMode('none'),

    overviewMaxReplicationLag:
      signals.overview.maxReplicationLag.asStat('Max replication lag')
      + commonlib.panels.generic.stat.base.stylize()
      + g.panel.stat.panelOptions.withDescription('Maximum replication lag across all secondaries.')
      + g.panel.stat.standardOptions.withUnit('s')
      + g.panel.stat.standardOptions.color.withMode('thresholds')
      + g.panel.stat.standardOptions.thresholds.withSteps([
        g.panel.stat.standardOptions.threshold.step.withColor('green')
        + g.panel.stat.standardOptions.threshold.step.withValue(null),
        g.panel.stat.standardOptions.threshold.step.withColor('yellow')
        + g.panel.stat.standardOptions.threshold.step.withValue(10),
        g.panel.stat.standardOptions.threshold.step.withColor('red')
        + g.panel.stat.standardOptions.threshold.step.withValue(60),
      ])
      + g.panel.stat.options.reduceOptions.withCalcs(['lastNotNull'])
      + g.panel.stat.options.withGraphMode('none'),

    // Per-instance panels
    overviewInstanceStates:
      signals.overview.replicaSetStateByInstance.asStatusHistory('Instance states')
      + commonlib.panels.generic.statusHistory.base.stylize()
      + g.panel.statusHistory.panelOptions.withDescription('Replica set state per instance over time.')
      + g.panel.statusHistory.standardOptions.withMappings([replicaSetStateMappings])
      + g.panel.statusHistory.options.withShowValue('auto'),

    overviewConnectionsByInstance:
      signals.overview.connectionsByInstance.asTimeSeries('Connections by instance')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Current connections per instance.')
      + withTableLegend
      + g.panel.timeSeries.standardOptions.withUnit('short'),

    overviewOpsByInstance:
      signals.overview.opsByInstance.asTimeSeries('Operations by instance')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Operations per second per instance.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + withTableLegend
      + g.panel.timeSeries.standardOptions.withUnit('ops'),

    overviewReplicationLagByInstance:
      signals.overview.replicationLagByInstance.asTimeSeries('Replication lag by instance')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Replication lag of each secondary. A primary has no series.')
      + withTableLegend
      + g.panel.timeSeries.standardOptions.withUnit('s'),
  },
}
