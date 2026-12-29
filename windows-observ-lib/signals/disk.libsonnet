local commonlib = import 'common-lib/common/main.libsonnet';

function(this)
  {
    filteringSelector: this.filteringSelector,
    groupLabels: this.groupLabels,
    instanceLabels: this.instanceLabels,
    enableLokiLogs: this.enableLokiLogs,
    aggLevel: 'none',
    aggFunction: 'avg',
    aggKeepLabels: ['volume'],
    rangeFunction: 'irate',
    discoveryMetric: {
      prometheus: 'windows_logical_disk_size_bytes',
      prometheus_pre_0_32: self.prometheus,
    },
    signals: {
      diskTotal: {
        name: 'Disk total',
        nameShort: 'Total',
        type: 'gauge',
        description: 'Total disk space in bytes',
        unit: 'bytes',
        sources: {
          prometheus: {
            expr: 'windows_logical_disk_size_bytes{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}',
          },
        },
      },
      diskFree: {
        name: 'Disk free',
        nameShort: 'Free',
        type: 'gauge',
        description: 'Free disk space in bytes',
        unit: 'bytes',
        sources: {
          prometheus: {
            expr: 'windows_logical_disk_free_bytes{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}',
            legendCustomTemplate: '{{ volume }} available',
          },
        },
      },
      diskUsed: {
        name: 'Disk used',
        nameShort: 'Used',
        type: 'gauge',
        description: 'Used disk space in bytes',
        unit: 'bytes',
        sources: {
          prometheus: {
            expr: 'windows_logical_disk_size_bytes{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}-windows_logical_disk_free_bytes{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}',
            legendCustomTemplate: '{{ volume }} used',
          },
        },
      },
      diskUsagePercent: {
        name: 'Disk usage',
        nameShort: 'Usage',
        type: 'gauge',
        description: 'Disk usage percentage',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: '100 - windows_logical_disk_free_bytes{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}/windows_logical_disk_size_bytes{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}*100',
            legendCustomTemplate: '{{ volume }} used',
          },
        },
      },
      diskC: {
        name: 'C: drive',
        nameShort: 'C:',
        type: 'gauge',
        description: 'C: drive metrics',
        unit: 'bytes',
        sources: {
          prometheus: {
            expr: 'windows_logical_disk_size_bytes{volume="C:", %(queriesSelector)s}',
          },
        },
      },
      diskCUsage: {
        name: 'C: drive usage',
        nameShort: 'C: Used',
        type: 'gauge',
        description: 'C: drive usage in bytes',
        unit: 'bytes',
        sources: {
          prometheus: {
            expr: 'windows_logical_disk_size_bytes{volume="C:", %(queriesSelector)s}-windows_logical_disk_free_bytes{volume="C:", %(queriesSelector)s}',
          },
        },
      },
      diskCUsagePercent: {
        name: 'C: drive usage',
        nameShort: 'C: Used',
        type: 'gauge',
        description: 'C: drive usage percentage',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: '100 - windows_logical_disk_free_bytes{volume="C:", %(queriesSelector)s}/windows_logical_disk_size_bytes{volume="C:", %(queriesSelector)s}*100',
          },
        },
      },
      diskIOReadBytes: {
        name: 'Disk read bytes',
        nameShort: 'Read',
        type: 'counter',
        description: 'Disk read bytes per second',
        unit: 'Bps',
        sources: {
          prometheus: {
            expr: 'windows_logical_disk_read_bytes_total{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}',
            legendCustomTemplate: '{{ volume }} read',
          },
        },
      },
      diskIOWriteBytes: {
        name: 'Disk write bytes',
        nameShort: 'Write',
        type: 'counter',
        description: 'Disk write bytes per second',
        unit: 'Bps',
        sources: {
          prometheus: {
            expr: 'windows_logical_disk_write_bytes_total{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}',
            legendCustomTemplate: '{{ volume }} written',
          },
        },
      },
      diskIOUtilization: {
        name: 'Disk I/O utilization',
        nameShort: 'I/O util',
        type: 'raw',
        description: 'Disk I/O utilization percentage',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: '(1-clamp_max(irate(windows_logical_disk_idle_seconds_total{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}[%(interval)s]),1)) * 100',
            legendCustomTemplate: '{{ volume }} io util',
          },
        },
      },
      diskReadQueue: {
        name: 'Disk read queue',
        nameShort: 'Read queue',
        type: 'counter',
        description: 'Average read requests queued',
        unit: 'short',
        sources: {
          // windows_exporter v0.32.0 removes avg_read_requests_queued. Its replacement is the rate of read_seconds_total.
          prometheus: self.prometheus_pre_0_32 {
            expr: 'windows_logical_disk_read_seconds_total{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}',
          },
          prometheus_pre_0_32: {
            expr: 'windows_logical_disk_avg_read_requests_queued{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}',
            legendCustomTemplate: '{{ volume }} read queue',
          },
          prometheus_pre_0_31: self.prometheus_pre_0_32,
          prometheus_pre_0_30: self.prometheus_pre_0_32,
        },
      },
      diskWriteQueue: {
        name: 'Disk write queue',
        nameShort: 'Write queue',
        type: 'counter',
        description: 'Average write requests queued',
        unit: 'short',
        sources: {
          // windows_exporter v0.32.0 removes avg_write_requests_queued. Its replacement is the rate of write_seconds_total.
          prometheus: self.prometheus_pre_0_32 {
            expr: 'windows_logical_disk_write_seconds_total{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}',
          },
          prometheus_pre_0_32: {
            expr: 'windows_logical_disk_avg_write_requests_queued{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}',
            legendCustomTemplate: '{{ volume }} write queue',
          },
          prometheus_pre_0_31: self.prometheus_pre_0_32,
          prometheus_pre_0_30: self.prometheus_pre_0_32,
        },
      },
      diskReadTime: {
        name: 'Disk read time',
        nameShort: 'Read time',
        type: 'raw',
        description: 'Average disk read time',
        unit: 's',
        sources: {
          prometheus: {
            expr: 'irate(windows_logical_disk_read_seconds_total{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}[%(interval)s]) / irate(windows_logical_disk_reads_total{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}[%(interval)s])',
            legendCustomTemplate: '{{ volume }} avg read time',
          },
        },
      },
      diskWriteTime: {
        name: 'Disk write time',
        nameShort: 'Write time',
        type: 'raw',
        description: 'Average disk write time',
        unit: 's',
        sources: {
          prometheus: {
            expr: 'irate(windows_logical_disk_write_seconds_total{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}[%(interval)s]) / irate(windows_logical_disk_writes_total{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}[%(interval)s])',
            legendCustomTemplate: '{{ volume }} avg write time',
          },
        },
      },
      // diskReadLatency and diskWriteLatency repeat diskReadTime and diskWriteTime with rate and a zero guard for the alerts. A raw expression cannot switch from the panels' irate.
      diskReadLatency: {
        name: 'Disk read latency',
        nameShort: 'Read latency',
        type: 'raw',
        description: 'Average time per read operation',
        unit: 's',
        sources: {
          // v0.20.0 to v0.32.1 export these counters with the same names and meaning, so one source serves every metricsSource.
          prometheus: {
            expr: 'rate(windows_logical_disk_read_seconds_total{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}[%(interval)s]) / (rate(windows_logical_disk_reads_total{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}[%(interval)s]) > 0)',
            legendCustomTemplate: '{{ volume }} read latency',
          },
        },
      },
      diskWriteLatency: {
        name: 'Disk write latency',
        nameShort: 'Write latency',
        type: 'raw',
        description: 'Average time per write operation',
        unit: 's',
        sources: {
          // v0.20.0 to v0.32.1 export these counters with the same names and meaning, so one source serves every metricsSource.
          prometheus: {
            expr: 'rate(windows_logical_disk_write_seconds_total{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}[%(interval)s]) / (rate(windows_logical_disk_writes_total{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}[%(interval)s]) > 0)',
            legendCustomTemplate: '{{ volume }} write latency',
          },
        },
      },
      diskReads: {
        name: 'Disk reads',
        nameShort: 'Reads',
        type: 'counter',
        description: 'Disk reads per second',
        unit: 'short',
        sources: {
          prometheus: {
            expr: 'windows_logical_disk_reads_total{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}',
            legendCustomTemplate: '{{ volume }} reads',
          },
        },
      },
      diskWrites: {
        name: 'Disk writes',
        nameShort: 'Writes',
        type: 'counter',
        description: 'Disk writes per second',
        unit: 'short',
        sources: {
          prometheus: {
            expr: 'windows_logical_disk_writes_total{volume!~"' + this.ignoreVolumes + '", %(queriesSelector)s}',
            legendCustomTemplate: '{{ volume }} writes',
          },
        },
      },
      diskDriveStatus: {
        name: 'Disk drive status',
        nameShort: 'Disk status',
        type: 'gauge',
        description: 'Physical disk drive status',
        unit: 'short',
        sources: {
          // windows_exporter v0.32.0 replaces the name label with device_id. Copy it to name for the legend and alert.
          prometheus: self.prometheus_pre_0_32 {
            expr: 'label_replace(windows_diskdrive_status{device_id!="", %(queriesSelector)s}, "name", "$1", "device_id", "(.+)")',
          },
          // name!="" keeps v0.32.0 series out, so the default list does not return them twice.
          prometheus_pre_0_32: {
            expr: 'windows_diskdrive_status{name!="", %(queriesSelector)s}',
            legendCustomTemplate: '{{ name }}',
            valueMappings: [
              {
                type: 'value',
                options: {
                  '1': {
                    text: 'OK',
                    color: 'light-green',
                    index: 1,
                  },
                  '0': {
                    text: 'Not OK',
                    color: 'light-red',
                    index: 0,
                  },
                },
              },
            ],
          },
          prometheus_pre_0_31: self.prometheus_pre_0_32,
          prometheus_pre_0_30: self.prometheus_pre_0_32 {
            expr: 'windows_diskdrive_status{name!="", %(queriesSelector)s} or windows_disk_drive_status{%(queriesSelector)s}',
          },
        },
      },
    },
  }
