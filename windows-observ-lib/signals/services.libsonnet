local commonlib = import 'common-lib/common/main.libsonnet';

function(this)
  {
    filteringSelector: this.filteringSelector,
    groupLabels: this.groupLabels,
    instanceLabels: this.instanceLabels,
    enableLokiLogs: this.enableLokiLogs,
    aggLevel: 'none',
    aggFunction: 'avg',
    discoveryMetric: {
      prometheus: 'windows_service_state',
      prometheus_pre_0_32: self.prometheus,
      prometheus_pre_0_30: 'windows_service_status',
    },
    signals: {
      serviceStatus: {
        name: 'Service status',
        nameShort: 'Status',
        type: 'gauge',
        description: 'Windows service status',
        unit: 'short',
        //https://github.com/prometheus-community/windows_exporter/pull/1584
        optional: true,
        sources: {
          prometheus_pre_0_30: {
            expr: 'windows_service_status{%(queriesSelector)s}',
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
        },
      },
      serviceNotHealthy: {
        name: 'Service not healthy',
        nameShort: 'Not healthy',
        type: 'gauge',
        description: 'Service not in healthy state',
        unit: 'short',
        optional: true,
        sources: {

          prometheus_pre_0_30: {
            expr: 'windows_service_status{status!~"starting|stopping|ok", %(queriesSelector)s}',
            legendCustomTemplate: '{{ name }} ({{ status }})',
          },
        },
      },
      serviceAutoNotRunning: {
        name: 'Automatic service not running',
        nameShort: 'Not running',
        type: 'raw',
        description: 'Service that starts automatically but is not running. Trigger-start services are skipped.',
        unit: 'short',
        optional: true,
        // windows_exporter v0.32.0 adds trigger_start. Older sources must not fall back to it.
        sources: if std.member(this.metricsSource, 'prometheus') then {
          prometheus: {
            expr: |||
              windows_service_start_mode{service!="", start_mode="auto", %(queriesSelector)s} == 1
              and ignoring (start_mode, state) (windows_service_state{service!="", state="running", %(queriesSelector)s} == 0)
              unless ignoring (start_mode, display_name, run_as, path_name, delayed_start, trigger_start) (windows_service_info{service!="", trigger_start="true", %(queriesSelector)s} == 1)
            |||,
            legendCustomTemplate: '{{ service }}',
          },
        } else {},
      },

      ntpDelay: {
        name: 'NTP round trip delay',
        nameShort: 'NTP delay',
        type: 'gauge',
        description: 'NTP round trip delay in seconds',
        unit: 's',
        sources: {
          prometheus: {
            expr: 'windows_time_ntp_round_trip_delay_seconds{%(queriesSelector)s}',
          },
        },
      },
      ntpTimeOffset: {
        name: 'NTP time offset',
        nameShort: 'NTP offset',
        type: 'gauge',
        description: 'NTP computed time offset in seconds',
        unit: 's',
        sources: {
          prometheus: {
            expr: 'windows_time_computed_time_offset_seconds{%(queriesSelector)s}',
          },
        },
      },
    },
  }
