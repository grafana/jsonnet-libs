{
  new(this): {
    local config = this.config,
    local signals = this.signals,
    local xtd = import 'github.com/jsonnet-libs/xtd/main.libsonnet',
    local instanceLabel = xtd.array.slice(config.instanceLabels, -1)[0],
    // query() is unsupported by Grafana-managed alerting. Query-based descriptions are opt-in via alertsQueryTemplateEnabled.
    local queryDescription(text) = if config.alertsQueryTemplateEnabled then text else '',
    // The network signals use irate for panels. Alerts average them with rate instead.
    local rated(signal) = '(%s)' % signal.withRangeFunction('rate').asRuleExpression(),
    // Upstream windows_exporter runbooks, pinned to the release the lib targets.
    local runbookUrl(name) = 'https://github.com/prometheus-community/windows_exporter/blob/v0.32.1/docs/runbooks/%s.md' % name,
    // One value drives both `for` and the "N minutes" text of the alerts that quote it.
    local sustainedMinutes = 15,
    local sustainedFor = '%dm' % sustainedMinutes,
    local sustainedText = '%d minutes' % sustainedMinutes,
    // The reboot signal is wrapped by hand because withOffset cannot look back past the 5m staleness window.
    local rebootLookback = '1h',
    local rebootStep = '1m',
    local rebootOffset = '10m',
    local ADAlerts = [
      {
        alert: 'WinADHighPendingReplicationOperations',
        expr: |||
          (%s) >= %s
        ||| % [
          signals.activeDirectory.replicationPendingOperations.asRuleExpression(),
          config.alertsHighPendingReplicationOperations,
        ],
        'for': '10m',
        keep_firing_for: '5m',
        labels: {
          severity: 'warning',
        },
        annotations: {
          summary: 'There is a high number of pending replication operations in Active Directory. A high number of pending operations sustained over a period of time can indicate a problem with replication.',
          runbook_url: runbookUrl('windowsadpendingreplication'),
          description: |||
            The number of pending replication operations on {{$labels.%s}} is {{ printf "%%.2f" $value }} which is at or above the threshold of %s.
          ||| % [instanceLabel, config.alertsHighPendingReplicationOperations],
        },
      },
      {
        alert: 'WinADHighReplicationSyncRequestFailures',
        expr: |||
          (%s) > %s
        ||| % [
          signals.activeDirectory.adReplicationSyncRequestFailures.asRuleExpression(),
          config.alertsHighReplicationSyncRequestFailures,
        ],
        'for': '5m',
        keep_firing_for: '5m',
        labels: {
          severity: 'critical',
        },
        annotations: {
          summary: 'There are a number of replication synchronization request failures. These can cause authentication failures, outdated information being propagated across domain controllers, and potentially data loss or inconsistencies.',
          runbook_url: runbookUrl('windowsadreplicationfailures'),
          description: |||
            The number of replication sync request failures on {{$labels.%s}} is {{ printf "%%.2f" $value }} which is above the threshold of %s.
          ||| % [instanceLabel, config.alertsHighReplicationSyncRequestFailures],
        },
      },
      {
        alert: 'WinADHighPasswordChanges',
        expr: |||
          (%s) > %s
        ||| % [
          signals.activeDirectory.adPasswordChanges.asRuleExpression(),
          config.alertsHighPasswordChanges,
        ],
        // 2m, under the 5m default, because one burst holds increase[5m] above the threshold for only 4m.
        'for': '2m',
        keep_firing_for: '24h',
        labels: {
          severity: 'warning',
        },
        annotations: {
          summary: 'There is a high number of password changes. This may indicate unauthorized changes or attacks.',
          description: |||
            The number of password changes on {{$labels.%s}} is {{ printf "%%.2f" $value }} which is greater than the threshold of %s. This alert would resolve itself if no new anomalies are detected within 24 hours.
          ||| % [instanceLabel, config.alertsHighPasswordChanges],
        },
      },
      {
        alert: 'WinADMetricsDown',
        expr: |||
          (%s) == 0
        ||| % [
          signals.activeDirectory.adMetricsDown.asRuleExpression(),
        ],
        'for': '5m',
        labels: {
          severity: 'critical',
        },
        annotations: {
          summary: 'Windows Active Directory metrics are down.',
          runbook_url: runbookUrl('windowsexporterdown'),
          description: 'There are no available metrics for Windows Active Directory integration from instance {{$labels.%s}}.' % instanceLabel,
        },
      },
    ],
    groups: [
      {
        name: 'windows-alerts-' + config.uid,
        rules: [
                 {
                   alert: 'WindowsCPUHighUsage',
                   expr: |||
                     (%s) > %s
                   ||| % [
                     signals.cpu.cpuUsage.asRuleExpression(),
                     config.alertsCPUThresholdWarning,
                   ],
                   'for': '15m',
                   keep_firing_for: '5m',
                   labels: {
                     severity: 'warning',
                   },
                   annotations: {
                     summary: 'High CPU usage on Windows host.',
                     runbook_url: runbookUrl('windowscpuhighusage'),
                     description: |||
                       CPU usage on host {{ $labels.%s }} is above %s%%. The current value is {{ $value | printf "%%.2f" }}%%.
                     ||| % [instanceLabel, config.alertsCPUThresholdWarning],
                   },
                 },
                 {
                   alert: 'WindowsCPUSaturation',
                   // The queue length is an instantaneous sample, so it is averaged over alertsInterval.
                   expr: |||
                     (%(queue)s) / ((%(cores)s) > 0) > %(threshold)s
                   ||| % {
                     queue: signals.cpu.cpuQueueLength.withExprWrappersMixin(['avg_over_time(', '[%(interval)s])']).asRuleExpression(),
                     cores: signals.system.cpuCount.asRuleExpression(),
                     threshold: config.alertsCPUSaturationThresholdWarning,
                   },
                   'for': sustainedFor,
                   labels: {
                     severity: 'warning',
                   },
                   annotations: {
                     summary: 'Windows processor queue is long.',
                     runbook_url: runbookUrl('windowscpusaturation'),
                     description: 'More than %s threads per logical processor have been waiting for CPU time on {{ $labels.%s }} for %s. The current value is {{ printf "%%.2f" $value }}.' % [config.alertsCPUSaturationThresholdWarning, instanceLabel, sustainedText],
                   },
                 },
                 {
                   alert: 'WindowsMemoryHighUtilization',
                   expr: |||
                     (%s) > %s
                   ||| % [
                     signals.memory.memoryUsagePercent.asRuleExpression(),
                     config.alertMemoryUsageThresholdCritical,
                   ],
                   'for': '15m',
                   keep_firing_for: '5m',
                   labels: {
                     severity: 'critical',
                   },
                   annotations: {
                     summary: 'High memory usage on Windows host.',
                     runbook_url: runbookUrl('windowsmemoryhighusage'),
                     description: |||
                                    Memory usage on host {{ $labels.%(instanceLabel)s }} is critically high, with {{ printf "%%.2f" $value }}%% of total memory used.
                                    This exceeds the threshold of %(threshold)s%%.
                                  ||| % {
                                    instanceLabel: instanceLabel,
                                    threshold: config.alertMemoryUsageThresholdCritical,
                                  }
                                  + queryDescription(|||
                                    Current memory free: {{ with printf `%(memoryFree)s` $labels.%(instanceLabel)s | query | first | value | humanize }}{{ . }}{{ end }}.
                                    Total memory: {{ with printf `%(memoryTotal)s` $labels.%(instanceLabel)s | query | first | value | humanize }}{{ . }}{{ end }}.
                                  ||| % {
                                    instanceLabel: instanceLabel,
                                    memoryFree: signals.memory.memoryFree.withFilteringSelectorMixin(instanceLabel + '="%[1]s"').asRuleExpression(),
                                    memoryTotal: signals.memory.memoryTotal.withFilteringSelectorMixin(instanceLabel + '="%[1]s"').asRuleExpression(),
                                  })
                                  + |||
                                    Consider investigating processes consuming high memory or increasing available memory.
                                  |||,
                   },
                 },
                 {
                   alert: 'WindowsDiskAlmostOutOfSpace',
                   expr: |||
                     (%s) > %s
                   ||| % [
                     signals.disk.diskUsagePercent.asRuleExpression(),
                     config.alertDiskUsageThresholdCritical,
                   ],
                   'for': '15m',
                   keep_firing_for: '5m',
                   labels: {
                     severity: 'critical',
                   },
                   annotations: {
                     summary: 'Disk is almost full on Windows host.',
                     runbook_url: runbookUrl('windowsdiskalmostfull'),
                     description: |||
                                    Disk space on volume {{ $labels.volume }} of host {{ $labels.%s }} is critically low, with {{ printf "%%.2f" $value }}%% of total space used.
                                    This exceeds the threshold of %s%%.
                                  ||| % [instanceLabel, config.alertDiskUsageThresholdCritical]
                                  + queryDescription(|||
                                    Current disk free: {{ with printf `%(diskFree)s` $labels.volume $labels.%(instanceLabel)s | query | first | value | humanize }}{{ . }}{{ end }}.
                                    Total disk size: {{ with printf `%(diskTotal)s` $labels.volume $labels.%(instanceLabel)s | query | first | value | humanize }}{{ . }}{{ end }}.
                                  ||| % {
                                    instanceLabel: instanceLabel,
                                    diskFree: signals.disk.diskFree.withFilteringSelectorMixin('volume="%[1]s", ' + instanceLabel + '="%[2]s"').asRuleExpression(),
                                    diskTotal: signals.disk.diskTotal.withFilteringSelectorMixin('volume="%[1]s", ' + instanceLabel + '="%[2]s"').asRuleExpression(),
                                  })
                                  + |||
                                    Consider cleaning up unnecessary files or increasing disk capacity.
                                  |||,
                   },
                 },
                 {
                   alert: 'WindowsDiskDriveNotHealthy',
                   // One series per status, 1 on the current one. Unknown is skipped, as upstream does, because some USB and virtual drives report it permanently.
                   expr: |||
                     (%s) == 1
                   ||| % [
                     signals.disk.diskDriveStatus.withFilteringSelectorMixin('status!="OK",status!="Unknown"').asRuleExpression(),
                   ],
                   'for': '5m',
                   labels: {
                     severity: 'critical',
                   },
                   annotations: {
                     summary: 'Windows physical disk is not healthy.',
                     runbook_url: runbookUrl('windowsdiskdrivenotok'),
                     description: 'Windows disk {{ $labels.name }} is not in a healthy state. Its status is {{ $labels.status }}.',
                   },
                 },
                 {
                   alert: 'WindowsDiskReadLatencyHigh',
                   expr: |||
                     (%s) > %s
                   ||| % [
                     signals.disk.diskReadLatency.asRuleExpression(),
                     config.alertsDiskLatencyThresholdWarning,
                   ],
                   'for': sustainedFor,
                   labels: {
                     severity: 'warning',
                   },
                   annotations: {
                     summary: 'Windows disk read latency is high.',
                     runbook_url: runbookUrl('windowsdiskreadlatencyhigh'),
                     description: 'Volume {{ $labels.volume }} on {{ $labels.%s }} has averaged more than %s seconds per read operation for %s. The current value is {{ $value | humanizeDuration }}.' % [instanceLabel, config.alertsDiskLatencyThresholdWarning, sustainedText],
                   },
                 },
                 {
                   alert: 'WindowsDiskWriteLatencyHigh',
                   expr: |||
                     (%s) > %s
                   ||| % [
                     signals.disk.diskWriteLatency.asRuleExpression(),
                     config.alertsDiskLatencyThresholdWarning,
                   ],
                   'for': sustainedFor,
                   labels: {
                     severity: 'warning',
                   },
                   annotations: {
                     summary: 'Windows disk write latency is high.',
                     runbook_url: runbookUrl('windowsdiskwritelatencyhigh'),
                     description: 'Volume {{ $labels.volume }} on {{ $labels.%s }} has averaged more than %s seconds per write operation for %s. The current value is {{ $value | humanizeDuration }}.' % [instanceLabel, config.alertsDiskLatencyThresholdWarning, sustainedText],
                   },
                 },
                 {
                   alert: 'WindowsNetworkErrors',
                   expr: |||
                     (
                       (%(errorsReceived)s + %(errorsSent)s)
                       / ((%(packetsReceived)s + %(packetsSent)s) > 0)
                     ) * 100 > %(threshold)s
                   ||| % {
                     errorsReceived: rated(signals.network.networkErrorsReceived),
                     errorsSent: rated(signals.network.networkErrorsTransmitted),
                     packetsReceived: rated(signals.network.networkPacketsReceived),
                     packetsSent: rated(signals.network.networkPacketsTransmitted),
                     threshold: config.alertsNetworkErrorsThresholdWarning,
                   },
                   'for': sustainedFor,
                   labels: {
                     severity: 'warning',
                   },
                   annotations: {
                     summary: 'Windows network packet errors are high.',
                     runbook_url: runbookUrl('windowsnetworkerrors'),
                     description: 'Packet errors on interface {{ $labels.nic }} on {{ $labels.%s }} have exceeded %s%% of all packets for %s. The current value is {{ printf "%%.2f" $value }}%%.' % [instanceLabel, config.alertsNetworkErrorsThresholdWarning, sustainedText],
                   },
                 },
                 {
                   alert: 'WindowsNTPClientDelay',
                   expr: |||
                     (%s) > %s
                   ||| % [
                     signals.services.ntpDelay.asRuleExpression(),
                     config.alertsNTPClientDelayThresholdWarning,
                   ],
                   'for': '5m',
                   keep_firing_for: '5m',
                   labels: {
                     severity: 'warning',
                   },
                   annotations: {
                     summary: 'NTP client delay.',
                     description: 'Round-trip time of NTP client on instance {{ $labels.%s }} is greater than %s sec. Delay is {{ printf "%%.2f" $value }} sec.' % [instanceLabel, config.alertsNTPClientDelayThresholdWarning],
                   },
                 },
                 {
                   alert: 'WindowsNTPTimeOffset',
                   expr: |||
                     (%s) > %s
                   ||| % [
                     signals.services.ntpTimeOffset.asRuleExpression(),
                     config.alertsNTPTimeOffsetThresholdWarning,
                   ],
                   'for': '5m',
                   keep_firing_for: '5m',
                   labels: {
                     severity: 'warning',
                   },
                   annotations: {
                     summary: 'NTP time offset is too large.',
                     runbook_url: runbookUrl('windowsclockskewdetected'),
                     description: 'NTP time offset for instance {{ $labels.%s }} is greater than %s sec. Offset is {{ printf "%%.2f" $value }} sec.' % [instanceLabel, config.alertsNTPTimeOffsetThresholdWarning],
                   },
                 },
                 {
                   alert: 'WindowsNodeHasRebooted',
                   // No for: the condition holds only until uptime passes the threshold, which can be under 2m after a slow boot.
                   // last_over_time keeps the pre-reboot uptime when the host was down for longer than the 5m lookback.
                   expr: |||
                     (%(uptime)s) < %(threshold)s
                     and
                     last_over_time((%(uptime)s)[%(lookback)s:%(step)s] offset %(offset)s) > %(threshold)s
                   ||| % {
                     uptime: signals.system.uptime.asRuleExpression(),
                     threshold: config.alertsNodeRebootedUptimeThresholdInfo,
                     lookback: rebootLookback,
                     step: rebootStep,
                     offset: rebootOffset,
                   },
                   labels: {
                     severity: 'info',
                   },
                   annotations: {
                     summary: 'Node has rebooted.',
                     runbook_url: runbookUrl('windowshostrebooted'),
                     description: 'Node {{ $labels.%s }} has rebooted {{ $value | humanize }} seconds ago.' % instanceLabel,
                   },
                 },
               ]
               // The signal is empty unless a v0.32.0 source is selected.
               + (if signals.services.serviceAutoNotRunning.asRuleExpression() != {} then
                    local serviceNotRunning =
                      if config.alertsServiceSelector == '' then signals.services.serviceAutoNotRunning
                      else signals.services.serviceAutoNotRunning.withFilteringSelectorMixin(config.alertsServiceSelector);
                    [
                      {
                        alert: 'WindowsServiceNotRunning',
                        expr: serviceNotRunning.asRuleExpression(),
                        'for': sustainedFor,
                        labels: {
                          severity: 'warning',
                        },
                        annotations: {
                          summary: 'Windows automatic service is not running.',
                          runbook_url: runbookUrl('windowsservicenotrunning'),
                          description: 'Service {{ $labels.service }} on {{ $labels.%s }} starts automatically but has not been running for %s.' % [instanceLabel, sustainedText],
                        },
                      },
                    ] else [])
               + (if std.member(config.metricsSource, 'prometheus_pre_0_30') then
                    [
                      {
                        alert: 'WindowsServiceNotHealthy',
                        expr: |||
                          (%s) > 0
                        ||| % [
                          signals.services.serviceNotHealthy.asRuleExpression(),
                        ],
                        'for': '5m',
                        labels: {
                          severity: 'critical',
                        },
                        annotations: {
                          summary: 'Windows service is not healthy.',
                          description: "Windows service {{ $labels.name }} is not in healthy state, currently in '{{ $labels.status }}'.",
                        },
                      },
                    ] else [])
               + (if config.enableADDashboard then ADAlerts else []),
      },
    ],
  },
}
