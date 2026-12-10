local g = import '../g.libsonnet';
local commonlib = import 'common-lib/common/main.libsonnet';

{
  new(this): {
    local signals = this.signals,
    local tsPanel = g.panel.timeSeries,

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

    instanceOverviewTable:
      signals.instance.uptime.asTable('Instances', format='table')
      + signals.instance.qps.asTableColumn()
      + signals.instance.replicaSetState.asTableColumn()
      + signals.instance.commandLatency.asTableColumn()
      + commonlib.panels.generic.table.base.stylize()
      + g.panel.table.panelOptions.withDescription('Per-instance overview: uptime, QPS, replica set state and command latency.')
      + g.panel.table.queryOptions.withInterval('2m')
      + g.panel.table.queryOptions.withTransformationsMixin([
        {
          id: 'organize',
          options: {
            // asTable() names each label column with the label capitalized.
            excludeByName: { [commonlib.utils.toSentenceCase(label)]: true for label in this.config.groupLabels },
            renameByName: { Service_name: 'Service name' },
          },
        },
      ])
      + g.panel.table.standardOptions.withOverridesMixin([
        { matcher: { id: 'byName', options: signals.instance.replicaSetState.signalName }, properties: [{ id: 'mappings', value: [replicaSetStateMappings] }] },
      ]),

    instanceCommandOps:
      signals.instance.opCountersTotal.asTimeSeries('Operations by type')
      + signals.instance.opCountersReplTotal.asPanelMixin()
      + signals.instance.ttlDeletedDocuments.asPanelMixin()
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Rate of operations by type.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('ops'),

    instanceConnections:
      signals.instance.connectionsCurrent.asTimeSeries('Connections')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Number of current connections.')
      + g.panel.timeSeries.standardOptions.withUnit('short'),

    instanceDocumentOps:
      signals.instance.documentOps.asTimeSeries('Document operations')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Rate of document operations by state.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('ops'),

    instanceLatencyDetail:
      signals.instance.latencyDetail.asTimeSeries('Latency detail')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Average operation latency by type.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('µs'),

    instanceQueuedOps:
      signals.instance.queuedOps.asTimeSeries('Queued operations')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Number of operations queued due to a lock.')
      + g.panel.timeSeries.standardOptions.withUnit('short'),

    instanceCursors:
      signals.instance.cursorsOpen.asTimeSeries('Cursors')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Number of open cursors by state.')
      + g.panel.timeSeries.standardOptions.withUnit('short'),

    instanceScannedObjects:
      signals.instance.queryExecutor.asTimeSeries('Scanned objects')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Rate of index keys and documents scanned by queries.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('ops'),

    instanceAsserts:
      signals.instance.asserts.asTimeSeries('Assert events')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Rate of assert events by type.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('ops'),

    instanceGetLastErrorWriteOps:
      signals.instance.getLastErrorNum.asTimeSeries('getLastError write operations')
      + signals.instance.getLastErrorTimeouts.asPanelMixin()
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Rate of getLastError write operations and timeouts.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('ops'),

    instanceQueryEfficiency:
      signals.instance.queryEfficiencyDoc.asTimeSeries('Query efficiency')
      + signals.instance.queryEfficiencyIndex.asPanelMixin()
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Query efficiency ratios (higher is better). Documents: fraction of scanned objects that were returned; Index: index keys scanned for each scanned object, which is above 100% when queries scan more index keys than documents, as with multikey indexes and covered queries. Low values point to collection scans or missing indexes.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('percentunit')
      + g.panel.timeSeries.standardOptions.withMin(0),

    instanceGetLastErrorWriteTime:
      signals.instance.getLastErrorWriteTime.asTimeSeries('getLastError write time')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Rate of getLastError write wait time.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('ms'),

    instancePageFaults:
      signals.instance.pageFaults.asTimeSeries('Page faults')
      + commonlib.panels.generic.timeSeries.base.stylize()
      + g.panel.timeSeries.panelOptions.withDescription('Rate of page faults.')
      + g.panel.timeSeries.queryOptions.withInterval('2m')
      + g.panel.timeSeries.standardOptions.withUnit('ops')
      + g.panel.timeSeries.standardOptions.withMin(0)
      + g.panel.timeSeries.fieldConfig.defaults.custom.withAxisSoftMax(1),
  },
}
