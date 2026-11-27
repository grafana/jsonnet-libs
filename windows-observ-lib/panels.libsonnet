local g = import './g.libsonnet';
local commonlib = import 'common-lib/common/main.libsonnet';
local utils = commonlib.utils;
{
  new(this):
    {
      local signals = this.signals,
      local table = g.panel.table,
      local fieldOverride = g.panel.table.fieldOverride,
      local instanceLabel = this.config.instanceLabels[0],
      local hostLabel = std.reverse(this.config.instanceLabels)[0],
      local datasourceParam = '${%s:queryparam}' % this.signals.system.getVariables().datasources.prometheus.name,
      // Set last, so it replaces the description the signals accumulate.
      local withDescription(description) = { description: description },
      local infoStat(signal, title, field, description) =
        signal.asStat()
        + g.panel.stat.panelOptions.withTitle(title)
        + { options+: { reduceOptions+: { fields: '/^%s$/' % field } } }
        + withDescription(description),
      local countStat(signal, title, description) =
        signal.withExprWrappersMixin(['sum(', ')']).asStat(title)
        + commonlib.panels.generic.stat.info.stylize()
        + withDescription(description),
      // Signal wrappers apply to each source before the `or`, which would give up to 50 series and a mean that drops older hosts.
      // The prototype wraps the combined expression once.
      local topkPercentage(signal, title, instanceLabels) =
        local panel = commonlib.panels.generic.timeSeries.topkPercentage.new(
          title=title,
          target=signal.asTarget(),
          topk=25,
          instanceLabels=instanceLabels,
          drillDownDashboardUid=this.grafana.dashboards.overview.uid,
        );
        // common-lib hard-codes ${datasource:queryparam}, which does not exist when Loki logs are enabled.
        panel {
          fieldConfig+: { defaults+: { links: [l { url: std.strReplace(l.url, '${datasource:queryparam}', datasourceParam) } for l in panel.fieldConfig.defaults.links] } },
        },
      local networkErrorsDescription = |||
        **Network errors**:

        Network errors refer to issues that occur during the transmission of data across a network. 

        These errors can result from various factors, including physical issues, jitter, collisions, noise and interference.

        Monitoring network errors is essential for diagnosing and resolving issues, as they can indicate problems with network hardware or environmental factors affecting network quality.

        **Dropped packets**:

        Dropped packets occur when data packets traveling through a network are intentionally discarded or lost due to congestion, resource limitations, or network configuration issues. 

        Common causes include network congestion, buffer overflows, QoS settings, and network errors, as corrupted or incomplete packets may be discarded by receiving devices.

        Dropped packets can impact network performance and lead to issues such as degraded voice or video quality in real-time applications.
      |||,
      local networkErrorSignals = [
        signals.network.networkErrorsTransmitted,
        signals.network.networkErrorsReceived,
        signals.network.networkPacketsReceivedUnknown,
        signals.network.networkDiscardsTransmitted,
        signals.network.networkDiscardsReceived,
      ],
      local cpuUsageDescription = |||
        Total CPU utilization percent is a metric that indicates the overall level of central processing unit (CPU) usage in a computer system.
        It represents the combined load placed on all CPU cores or processors.

        For instance, if the total CPU utilization percent is 50%, it means that,
        on average, half of the CPU's processing capacity is being used to execute tasks. A higher percentage indicates that the CPU is working more intensively, potentially leading to system slowdowns if it remains consistently high.
      |||,
      local adTableColumn(name) =
        fieldOverride.byName.new(name)
        + fieldOverride.byName.withProperty('custom.displayMode', 'gradient-gauge')
        + fieldOverride.byName.withProperty('custom.align', 'left')
        + fieldOverride.byName.withPropertiesFromOptions(
          table.standardOptions.withUnit('ops')
          + table.standardOptions.color.withMode('continuous-BlPu')
        ),
      // Joins one label's values into columns. asTable() merges on aggregation labels, which these tables do not use.
      local adTableTransformations(valueLabel, columns) =
        table.queryOptions.withTransformationsMixin(
          [
            {
              id: 'joinByLabels',
              options: {
                join: [hostLabel],
                value: valueLabel,
              },
            },
            {
              id: 'groupBy',
              options: {
                fields: {
                  [hostLabel]: {
                    aggregations: [],
                    operation: 'groupby',
                  },
                } + {
                  [std.asciiLower(c)]: {
                    aggregations: ['lastNotNull'],
                    operation: 'aggregate',
                  }
                  for c in columns
                },
              },
            },
          ]
        ),

      fleetOverviewTable:
        // Joined by instance with joinByField. asTable() merges on aggregation labels instead, so the columns are added here.
        commonlib.panels.generic.table.base.new(
          'Fleet overview',
          targets=
          [
            signals.system.osInfo.asTableTarget() + g.query.prometheus.withRefId('OS Info'),
            signals.system.uptime.asTableTarget() + g.query.prometheus.withRefId('Uptime'),
            signals.system.cpuCount.asTableTarget() + g.query.prometheus.withRefId('Cores'),
            signals.cpu.cpuUsage.asTableTarget() + g.query.prometheus.withRefId('CPU usage'),
            signals.memory.memoryTotal.asTableTarget() + g.query.prometheus.withRefId('Memory total'),
            signals.memory.memoryUsagePercent.asTableTarget() + g.query.prometheus.withRefId('Memory usage'),
            signals.disk.diskC.asTableTarget() + g.query.prometheus.withRefId('Disk C: total'),
            signals.disk.diskCUsagePercent.asTableTarget() + g.query.prometheus.withRefId('Disk C: used'),
            signals.alerts.alertsCritical.asTableTarget() + g.query.prometheus.withRefId('CRITICAL'),
            signals.alerts.alertsWarning.asTableTarget() + g.query.prometheus.withRefId('WARNING'),
          ],
          description="All Windows instances' perfomance at a glance."
        )
        + g.panel.table.options.withFooter(
          value={
            reducer: ['sum'],
            show: true,
            fields: [
              'Value #Cores',
              'Value #Load 1',
              'Value #Memory total',
              'Value #Disk C: total',
            ],
          }
        )
        + commonlib.panels.system.table.uptime.stylizeByName('Uptime')
        + table.standardOptions.withOverridesMixin([
          fieldOverride.byRegexp.new('Product|^Hostname$')
          + fieldOverride.byRegexp.withProperty('custom.filterable', true),
          fieldOverride.byName.new(utils.toSentenceCase(instanceLabel))
          + fieldOverride.byName.withProperty('custom.filterable', true)
          + fieldOverride.byName.withProperty('links', [
            {
              targetBlank: false,
              title: 'Drill down to ${__field.name} ${__value.text}',
              url: 'd/%s?var-%s=${__data.fields.%s}&${__url_time_range}&%s' % [this.grafana.dashboards.overview.uid, instanceLabel, instanceLabel, datasourceParam],
            },
          ]),
          fieldOverride.byRegexp.new(std.join('|', std.map(utils.toSentenceCase, this.config.groupLabels)))
          + fieldOverride.byRegexp.withProperty('custom.filterable', true)
          + fieldOverride.byRegexp.withProperty('links', [
            {
              targetBlank: false,
              title: 'Filter by ${__field.name}',
              url: 'd/%s?var-${__field.name}=${__value.text}&${__url_time_range}&%s' % [this.grafana.dashboards.fleet.uid, datasourceParam],
            },
          ]),
          fieldOverride.byName.new('Cores')
          + fieldOverride.byName.withProperty('custom.width', 120),
          fieldOverride.byName.new('CPU usage')
          + fieldOverride.byName.withProperty('custom.width', 120)
          + fieldOverride.byName.withProperty('custom.displayMode', 'basic')
          + fieldOverride.byName.withPropertiesFromOptions(
            commonlib.panels.cpu.timeSeries.utilization.stylize()
          ),
          fieldOverride.byName.new('Memory total')
          + fieldOverride.byName.withProperty('custom.width', 120)
          + fieldOverride.byName.withPropertiesFromOptions(
            table.standardOptions.withUnit('bytes')
          ),
          fieldOverride.byName.new('Memory usage')
          + fieldOverride.byName.withProperty('custom.width', 120)
          + fieldOverride.byName.withProperty('custom.displayMode', 'basic')
          + fieldOverride.byName.withPropertiesFromOptions(
            commonlib.panels.cpu.timeSeries.utilization.stylize()
          ),
          fieldOverride.byName.new('Disk C: total')
          + fieldOverride.byName.withProperty('custom.width', 120)
          + fieldOverride.byName.withPropertiesFromOptions(
            table.standardOptions.withUnit('bytes')
          ),
          fieldOverride.byName.new('Disk C: used')
          + fieldOverride.byName.withProperty('custom.width', 120)
          + fieldOverride.byName.withProperty('custom.displayMode', 'basic')
          + fieldOverride.byName.withPropertiesFromOptions(
            table.standardOptions.withUnit('percent')
          )
          + fieldOverride.byName.withPropertiesFromOptions(
            commonlib.panels.cpu.timeSeries.utilization.stylize()
          ),
        ])
        + table.queryOptions.withTransformationsMixin(
          [
            {
              id: 'joinByField',
              options: {
                byField: instanceLabel,
                mode: 'outer',
              },
            },
            {
              id: 'filterFieldsByName',
              options: {
                include: {
                  //' 1' - would only match first occurence of group label, so no duplicates
                  pattern: std.join(' 1$|', this.config.groupLabels) + ' 1$|' + instanceLabel + '|product|^hostname$|Value.+',
                },
              },
            },
            {
              id: 'organize',
              options: {
                excludeByName: {
                  'Value #OS Info': true,
                },
                indexByName: {},
                renameByName:
                  {
                    product: 'Product',
                    [instanceLabel]: utils.toSentenceCase(instanceLabel),
                    hostname: 'Hostname',
                  }
                  +
                  // group labels are named as 'job 1' and so on.
                  {
                    [label + ' 1']: utils.toSentenceCase(label)
                    for label in this.config.groupLabels
                  },

              },
            },

            {
              id: 'renameByRegex',
              options: {
                regex: 'Value #(.*)',
                renamePattern: '$1',
              },
            },
          ]
        ),
      uptime:
        signals.system.uptime.withUnit('dtdurations').asStat('Uptime')
        + commonlib.panels.system.stat.uptime.stylize()
        + g.panel.stat.options.withReduceOptions({})
        + g.panel.stat.options.reduceOptions.withCalcsMixin(['lastNotNull'])
        + withDescription('The duration of time that has passed since the last reboot or system start.'),
      systemContextSwitchesAndInterrupts:
        signals.system.systemContextSwitches.asTimeSeries('Context switches/Interrupts')
        + signals.system.systemInterrupts.asPanelMixin()
        + commonlib.panels.generic.timeSeries.base.stylize()
        + g.panel.timeSeries.standardOptions.withUnit('short')
        + withDescription(|||
          Context switches occur when the operating system switches from running one process to another. Interrupts are signals sent to the CPU by external devices to request its attention.

          A high number of context switches or interrupts can indicate that the system is overloaded or that there are problems with specific devices or processes.
        |||),
      systemExceptions:
        signals.system.systemExceptions.asTimeSeries('System calls and exceptions')
        + signals.system.systemCalls.asPanelMixin()
        + commonlib.panels.generic.timeSeries.base.stylize()
        + g.panel.timeSeries.standardOptions.withUnit('short'),
      timeNtpStatus:
        signals.system.timeNtpStatus.asStatusHistory('NTP status')
        // The prototype limits points to avoid "Too many data points" and shows the state text in the cells.
        + g.panel.statusHistory.queryOptions.withMaxDataPoints(50)
        + g.panel.statusHistory.options.withShowValue('auto')
        + commonlib.panels.system.statusHistory.ntp.stylize()
        + g.panel.timeSeries.standardOptions.withNoValue('No data. Please check that "time" collector is enabled.')
        + withDescription('Status of time synchronization.'),
      timeNtpDelay:
        signals.system.timeNtpDelay.asTimeSeries('NTP delay')
        + signals.system.timeOffset.asPanelMixin()
        + commonlib.panels.generic.timeSeries.base.stylize()
        + g.panel.timeSeries.standardOptions.withUnit('s')
        + g.panel.timeSeries.standardOptions.withNoValue('No data. Please check that "time" collector is enabled.')
        + withDescription(|||
          NTP trip delay: Total roundtrip delay experienced by the NTP client in receiving a response from the server for the most recent request,
          in seconds. This is the time elapsed on the NTP client between transmitting a request to the NTP server and receiving a valid response from the server.

          Time offset: Absolute time offset between the system clock and the chosen time source, in seconds.
        |||),
      cpuCount:
        signals.system.cpuCount.withUnit('none').asStat('CPU count')
        + commonlib.panels.cpu.stat.count.stylize()
        + withDescription(|||
          CPU count is the number of processor cores or central processing units (CPUs) in a computer,
          determining its processing capability and ability to handle tasks concurrently.
        |||),
      cpuUsageTs:
        signals.cpu.cpuUsage.asTimeSeries('CPU usage')
        + commonlib.panels.cpu.timeSeries.utilization.stylize()
        + withDescription(cpuUsageDescription),
      cpuUsageTopk: topkPercentage(signals.cpu.cpuUsage, 'CPU usage', this.config.instanceLabels),
      cpuUsageStat:
        signals.cpu.cpuUsage.asStat('CPU usage')
        + commonlib.panels.cpu.stat.usage.stylize()
        + withDescription(cpuUsageDescription),
      cpuUsageByMode:
        signals.cpu.cpuUsageByMode.asTimeSeries('CPU usage by modes')
        + commonlib.panels.cpu.timeSeries.utilizationByMode.stylize()
        + withDescription(|||
          CPU usage by different modes.
        |||),
      cpuQueue:
        signals.cpu.cpuQueueLength.asTimeSeries('CPU average queue size')
        + commonlib.panels.generic.timeSeries.base.stylize()
        + g.panel.timeSeries.standardOptions.withUnit('short')
        + withDescription(|||
          The CPU average queue size in Windows, often referred to as the "Processor Queue Length" or "CPU Queue Length," is a metric that measures the number of threads or tasks waiting to be processed by the central processing unit (CPU) at a given moment.
          It is an essential performance indicator that reflects the workload and responsiveness of the CPU.
          When the CPU queue length is high, it indicates that there are more tasks in line for processing than the CPU can handle immediately.

          This can lead to system slowdowns, decreased responsiveness, and potential performance issues. High CPU queue lengths are often associated with CPU saturation, where the CPU is struggling to keep up with the demands placed on it.
        |||),
      memoryTotalBytes:
        signals.memory.memoryTotal.asStat('Memory total')
        + commonlib.panels.memory.stat.total.stylize()
        + withDescription(|||
          Amount of random-access memory (RAM) installed.
          It represents the system's available working memory that applications and the operating system use to perform tasks.
          A higher memory total generally leads to better system performance and the ability to run more demanding applications and processes simultaneously.
        |||),
      memoryPageTotalBytes:
        signals.memory.memoryPageTotal.asStat('Pagefile size')
        + commonlib.panels.memory.stat.total.stylize()
        + withDescription(|||
          A page file (also known as a "paging file") is an optional, hidden system file on a hard disk.
          Page files enable the system to remove infrequently accessed modified pages from physical memory to let the system use physical memory more efficiently for more frequently accessed pages.

          https://learn.microsoft.com/en-us/troubleshoot/windows-client/performance/introduction-to-the-page-file
        |||),
      memoryUsageStatPercent:
        signals.memory.memoryUsagePercent.asStat('Memory usage')
        + commonlib.panels.memory.stat.usage.stylize()
        + withDescription('RAM (random-access memory) currently in use by the operating system and running applications, in percent.'),
      memoryUsageTopKPercent: topkPercentage(signals.memory.memoryUsagePercent, 'Memory usage', this.config.instanceLabels),
      memoryUsageTsBytes:
        signals.memory.memoryUsed.asTimeSeries('Memory usage')
        + signals.memory.memoryTotal.asPanelMixin()
        + commonlib.panels.memory.timeSeries.usageBytes.stylize()
        + withDescription(|||
          RAM (random-access memory) currently in use by the operating system and running applications, in bytes.
        |||),
      diskTotalC:
        signals.disk.diskC.asStat('Disk C: size')
        + commonlib.panels.disk.stat.total.stylize()
        + withDescription(|||
          Total storage capacity on the primary hard drive (usually the system drive) of a computer running a Windows operating system.
        |||),
      // The prototype builds the total, used and free columns from two table targets.
      diskUsage: commonlib.panels.disk.table.usage.new(
        totalTarget=signals.disk.diskTotal.asTableTarget(),
        freeTarget=signals.disk.diskFree.asTableTarget(),
        groupLabel='volume'
      ),
      diskFreeTs:
        signals.disk.diskFree.asTimeSeries('Filesystem space available')
        + commonlib.panels.disk.timeSeries.available.stylize()
        + withDescription('Filesystem space utilisation in bytes.'),
      diskUsagePercentTopK: topkPercentage(signals.disk.diskUsagePercent, 'Disk space usage', this.config.instanceLabels + ['volume']),
      diskIOBytesPerSec:
        signals.disk.diskIOReadBytes.asTimeSeries('Disk reads/writes')
        + signals.disk.diskIOWriteBytes.asPanelMixin()
        + signals.disk.diskIOUtilization.asPanelMixin()
        + commonlib.panels.disk.timeSeries.ioBytesPerSec.stylize()
        + withDescription('Disk read/writes in bytes per second.'),
      diskIOutilPercentTopK: topkPercentage(signals.disk.diskIOUtilization, 'Disk IO', this.config.instanceLabels + ['volume']),
      diskIOps:
        signals.disk.diskReads.asTimeSeries('Disk I/O')
        + signals.disk.diskWrites.asPanelMixin()
        + commonlib.panels.disk.timeSeries.iops.stylize()
        + withDescription(|||
          The number of I/O requests per second for the device/volume.
        |||),
      diskQueue:
        signals.disk.diskReadQueue.asTimeSeries('Disk average queue')
        + signals.disk.diskWriteQueue.asPanelMixin()
        + commonlib.panels.disk.timeSeries.ioQueue.stylize()
        + withDescription('Disk average IO queue.'),
      diskIOWaitTime:
        signals.disk.diskReadTime.asTimeSeries('Disk average wait time')
        + signals.disk.diskWriteTime.asPanelMixin()
        + commonlib.panels.disk.timeSeries.ioWaitTime.stylize()
        + withDescription(|||
          The average time for requests issued to the device to be served.
          This includes the time spent by the requests in queue and the time spent servicing them.'
        |||),
      osInfo: infoStat(signals.system.osInfo, 'OS family', 'product', 'OS family includes various versions and editions of the Windows operating system.'),
      osVersion: infoStat(signals.system.osInfo, 'OS version', 'version', 'Version of Windows operating system.'),
      osTimezone: infoStat(signals.system.osTimezone, 'Timezone', 'timezone', 'Current system timezone.'),
      hostname: infoStat(signals.system.osInfo, 'Hostname', hostLabel, "System's hostname."),
      networkErrorsAndDroppedPerSec:
        std.foldl(
          function(panel, s) panel + s.asPanelMixin(),
          networkErrorSignals[1:],
          networkErrorSignals[0].asTimeSeries('Network errors and dropped packets'),
        )
        + commonlib.panels.network.timeSeries.errors.stylize()
        + commonlib.panels.network.timeSeries.errors.withNegateOutPackets()
        + withDescription(networkErrorsDescription),
      networkErrorsAndDroppedPerSecTopK:
        local topk(s) =
          s
          .withUnit('pps')
          .withExprWrappersMixin(['topk(25, ', ')>0.5'])
          .withLegendFormat('{{' + instanceLabel + '}}: ' + s.asTarget().legendFormat);
        std.foldl(
          function(panel, s) panel + topk(s).asPanelMixin(),
          networkErrorSignals[1:],
          topk(networkErrorSignals[0]).asTimeSeries('Network errors and dropped packets'),
        )
        + commonlib.panels.network.timeSeries.errors.stylize()
        + g.panel.timeSeries.fieldConfig.defaults.custom.withDrawStyle('points')
        + g.panel.timeSeries.fieldConfig.defaults.custom.withPointSize(5)
        + withDescription('Top 25.\n\n' + networkErrorsDescription),
      networkErrorsPerSec:
        signals.network.networkErrorsReceived.asTimeSeries('Network errors')
        + signals.network.networkErrorsTransmitted.asPanelMixin()
        + signals.network.networkPacketsReceivedUnknown.asPanelMixin()
        + commonlib.panels.network.timeSeries.errors.stylize()
        + commonlib.panels.network.timeSeries.errors.withNegateOutPackets()
        + withDescription(|||
          Network errors refer to issues that occur during the transmission of data across a network. 

          These errors can result from various factors, including physical issues, jitter, collisions, noise and interference.

          Monitoring network errors is essential for diagnosing and resolving issues, as they can indicate problems with network hardware or environmental factors affecting network quality.
        |||),
      networkDroppedPerSec:
        signals.network.networkDiscardsReceived.asTimeSeries('Dropped packets')
        + signals.network.networkDiscardsTransmitted.asPanelMixin()
        + commonlib.panels.network.timeSeries.dropped.stylize()
        + commonlib.panels.network.timeSeries.errors.withNegateOutPackets()
        + withDescription(|||
          Dropped packets occur when data packets traveling through a network are intentionally discarded or lost due to congestion, resource limitations, or network configuration issues. 

          Common causes include network congestion, buffer overflows, QoS settings, and network errors, as corrupted or incomplete packets may be discarded by receiving devices.

          Dropped packets can impact network performance and lead to issues such as degraded voice or video quality in real-time applications.
        |||),
      networkUsagePerSec:
        signals.network.networkBytesReceived.asTimeSeries('Network traffic')
        + signals.network.networkBytesTransmitted.asPanelMixin()
        + commonlib.panels.network.timeSeries.traffic.stylize()
        + commonlib.panels.network.timeSeries.traffic.withNegateOutPackets()
        + withDescription('Network traffic (bits per sec) measures data transmitted and received.'),
      networkPacketsPerSec:
        signals.network.networkPacketsReceived.asTimeSeries('Network packets')
        + signals.network.networkPacketsTransmitted.asPanelMixin()
        + commonlib.panels.network.timeSeries.packets.stylize()
        + commonlib.panels.network.timeSeries.traffic.withNegateOutPackets()
        + withDescription('Network packet count tracks the number of data packets transmitted and received over a network connection, providing insight into network activity and performance.'),

      alertsPanel:
        g.panel.alertList.new('Windows Active Directory alerts')
        + g.panel.alertList.options.UnifiedAlertListOptions.withAlertInstanceLabelFilter(signals.system.getVariables().queriesSelectorAdvancedSyntax),
      replicationPendingOperations: countStat(
        signals.activeDirectory.replicationPendingOperations,
        'Replication pending operations',
        |||
          The number of replication operations that are pending in Active Directory.
          These operations could include a variety of tasks, such as updating directory objects, processing changes made on other domain controllers, or applying new schema updates.
        |||
      ),
      directoryServiceThreads: countStat(
        signals.activeDirectory.directoryServiceThreads,
        'Directory service threads',
        |||
          The current number of active threads in the directory service.
        |||
      ),
      replicationPendingSynchronizations: countStat(
        signals.activeDirectory.replicationPendingSynchronizations,
        'Replication pending synchronizations',
        |||
          The number of synchronization requests that are pending in Active Directory. Synchronization in AD refers to the process of ensuring that changes (like updates to user accounts, group policies, etc.) are consistently applied across all domain controllers.
        |||
      ),
      ldapBindRequests:
        signals.activeDirectory.ldapBindRequests.withUnit('ops').asTimeSeries('LDAP bind requests')
        + commonlib.panels.generic.timeSeries.base.stylize()
        + withDescription(|||
          The rate at which LDAP bind requests are being made.
        |||),
      ldapOperations:
        signals.activeDirectory.ldapOperations.withUnit('ops').asTimeSeries('LDAP operations')
        + commonlib.panels.generic.timeSeries.base.stylize()
        + withDescription(|||
          The rate of LDAP read, search, and write operations.
        |||),
      bindOperationsOverview:
        local columns = ['Digest', 'DS_client', 'DS_server', 'External', 'Fast', 'LDAP', 'Negotiate', 'NTLM', 'Simple'];
        commonlib.panels.generic.table.base.new(
          'Bind operations overview',
          targets=[signals.activeDirectory.bindOperations.asTarget()],
        )
        + table.standardOptions.withOverridesMixin([adTableColumn(c) for c in columns])
        + adTableTransformations('bind_method', columns)
        + table.queryOptions.withTransformationsMixin([
          {
            id: 'filterFieldsByName',
            options: {
              include: {
                pattern: '%s|digest|ds_client|ds_server|external|fast|ldap|negotiate|ntlm|simple' % hostLabel,
              },
            },
          },
          {
            id: 'organize',
            options: {
              renameByName:
                { ['%s (lastNotNull)' % hostLabel]: utils.toSentenceCase(hostLabel) }
                + { [std.asciiLower(c) + ' (lastNotNull)']: c for c in columns },
            },
          },
        ])
        + withDescription(|||
          Distribution of different types of operations performed on the Active Directory database.
        |||),
      intrasiteReplicationTraffic:
        signals.activeDirectory.intrasiteReplicationTraffic.asTimeSeries('Intrasite replication traffic')
        + commonlib.panels.network.timeSeries.traffic.stylize()
        + g.panel.timeSeries.options.legend.withDisplayMode('table')
        + g.panel.timeSeries.options.legend.withPlacement('bottom')
        + g.panel.timeSeries.options.legend.withCalcs(['min', 'max', 'mean'])
        + withDescription(|||
          Rate of replication traffic between servers within the same site.
        |||),
      intersiteReplicationTraffic:
        signals.activeDirectory.intersiteReplicationTraffic.asTimeSeries('Intersite replication traffic')
        + commonlib.panels.network.timeSeries.traffic.stylize()
        + g.panel.timeSeries.options.legend.withDisplayMode('table')
        + g.panel.timeSeries.options.legend.withPlacement('bottom')
        + g.panel.timeSeries.options.legend.withCalcs(['min', 'max', 'mean'])
        + withDescription(|||
          Rate of replication traffic between servers across different sites.
        |||),
      inboundReplicationUpdates:
        signals.activeDirectory.inboundObjectsReplicationUpdates.asTimeSeries('Inbound replication updates')
        + signals.activeDirectory.inboundPropertiesReplicationUpdates.asPanelMixin()
        + commonlib.panels.generic.timeSeries.base.stylize()
        + g.panel.timeSeries.options.legend.withDisplayMode('table')
        + g.panel.timeSeries.options.legend.withPlacement('right')
        + g.panel.timeSeries.options.legend.withCalcs(['min', 'max', 'mean'])
        + withDescription(|||
          The rate of traffic received from other replication partners.
        |||),
      databaseOperationsOverview:
        local columns = ['Add', 'Delete', 'Modify', 'Recycle'];
        commonlib.panels.generic.table.base.new(
          'Database operations overview',
          targets=[signals.activeDirectory.databaseOperations.asTarget()],
        )
        + table.standardOptions.withOverridesMixin([adTableColumn(c) for c in columns])
        + adTableTransformations('operation', columns)
        + table.queryOptions.withTransformationsMixin([
          {
            id: 'organize',
            options: {
              renameByName: { [std.asciiLower(c) + ' (lastNotNull)']: c for c in columns },
            },
          },
        ])
        + withDescription(|||
          Distribution of different types of operations performed on the Active Directory database.
        |||),
      databaseOperations:
        signals.activeDirectory.databaseOperations.withUnit('ops').asTimeSeries('Database operations')
        + commonlib.panels.generic.timeSeries.base.stylize()
        + g.panel.timeSeries.options.legend.withDisplayMode('table')
        + g.panel.timeSeries.options.legend.withPlacement('right')
        + g.panel.timeSeries.options.legend.withCalcs(['min', 'max', 'mean'])
        + withDescription(|||
          The rate of database operations.
        |||),
    },
}
