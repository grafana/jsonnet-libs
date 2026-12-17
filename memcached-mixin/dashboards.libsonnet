local g = (import 'grafana-builder/grafana.libsonnet');

{
  grafanaDashboards+:: {
    // The instance label repeats across namespaces. Group by the cluster, namespace, job and instance of each pod.
    local perPod(expr) = 'sum by(%s, namespace, job, instance) (%s)' % [$._config.clusterLabel, expr],

    'memcached-overview.json':
      (
        g.dashboard('Memcached Overview') +
        {
          uid: '124d5222454213f748dbfaf69b77ec48',
          graphTooltip: $._config.graphTooltip,
          tags: $._config.tags,
        }
      )
      .addMultiTemplate('cluster', 'memcached_commands_total', $._config.clusterLabel, allValue='.*')
      .addMultiTemplate('namespace', 'memcached_commands_total{' + $._config.clusterLabel + '=~"$cluster"}', 'namespace', allValue='.*')
      .addMultiTemplate('job', 'memcached_commands_total{' + $._config.clusterLabel + '=~"$cluster",namespace=~"$namespace"}', 'job')
      .addMultiTemplate('instance', 'memcached_commands_total{' + $._config.clusterLabel + '=~"$cluster",namespace=~"$namespace",job=~"$job"}', 'instance')
      .addRow(
        g.row('Ops')
        .addPanel(
          g.panel('Hit Rate') +
          g.queryPanel(|||
            sum by (%(cluster)s, namespace, job) (rate(memcached_commands_total{%(cluster)s=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance", command="get", status="hit"}[$__rate_interval]))
            /
            sum by (%(cluster)s, namespace, job) (rate(memcached_commands_total{%(cluster)s=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance", command="get"}[$__rate_interval]))
          ||| % { cluster: $._config.clusterLabel }, '{{job}}') +
          {
            yaxes: g.yaxes({ format: 'percentunit', max: 1 }),
            fill: 0,
            description: 'Ratio of get hits to all get commands, for each job.',
          },
        )
        .addPanel(
          g.panel('Commands') +
          g.queryPanel('sum by(command, status) (rate(memcached_commands_total{' + $._config.clusterLabel + '=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"}[$__rate_interval]))', '{{command}} {{status}}')
        )
        .addPanel(
          g.panel('Evictions') +
          g.queryPanel(perPod('rate(memcached_items_evicted_total{' + $._config.clusterLabel + '=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"}[$__rate_interval])'), '{{instance}}')
        )
        .addPanel(
          g.panel('Stored') +
          g.queryPanel(perPod('rate(memcached_items_total{' + $._config.clusterLabel + '=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"}[$__rate_interval])'), '{{instance}}')
        )
      )
      .addRow(
        g.row('Connections')
        .addPanel(
          g.panel('Top 20 Highest Connection Usage') +
          g.queryPanel(|||
            topk(20,
              max by (%s, job, instance) (
                memcached_current_connections{%s=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"} / memcached_max_connections{%s=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"}
            ))
          ||| % [$._config.clusterLabel, $._config.clusterLabel, $._config.clusterLabel], '{{ ' + $._config.clusterLabel + ' }} / {{ job }} / {{ instance }}') +
          { yaxes: g.yaxes('percentunit') },
        )
        .addPanel(
          g.panel('Connections / sec') +
          g.queryPanel([
            perPod('rate(memcached_connections_total{' + $._config.clusterLabel + '=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"}[$__rate_interval])'),
          ], [
            '{{instance}}',
          ])
        )
        .addPanel(
          g.panel('Rejected Connections') +
          g.queryPanel(perPod('clamp_min(last_over_time(memcached_connections_rejected_total{' + $._config.clusterLabel + '=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"}[1h]) - last_over_time(memcached_connections_rejected_total{' + $._config.clusterLabel + '=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"}[1h] offset ${__interval_ms}ms), 0)'), '{{instance}}') +
          {
            description: |||
              Connections that memcached rejected at its connection limit, in each time step.

              - The exporter cannot read the stats of an instance at the limit. During that gap, this panel shows 0.
              - When the exporter reads the stats again, all rejects of the gap show at one time step.
              - The query keeps the last counter value for up to 1h. Rejects from a longer gap do not show.
              - A pod restart loses the rejects since the last stats read. After a gap, this is all rejects of the gap.
            |||,
          },
        )
        .addPanel(
          g.panel('Unreachable Instances') +
          g.queryPanel('sum by (' + $._config.clusterLabel + ', namespace, job) (memcached_up{' + $._config.clusterLabel + '=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"} == bool 0)', '{{job}}') +
          {
            description: |||
              Instances with `memcached_up` 0. This includes:

              - Instances at the connection limit. In the default `maxconns_fast` mode, memcached rejects the exporter connection.
              - Instances where memcached is down or not yet listening, for example during a restart.
              - Instances that do not send their stats before the exporter timeout.

              An instance with no running exporter has no `memcached_up` series. It does not show here.
            |||,
          },
        )
      )
      .addRow(
        g.row('Resources')
        .addPanel(
          g.panel('CPU') +
          g.queryPanel(perPod(|||
            rate(memcached_process_user_cpu_seconds_total{%(cluster)s=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"}[$__rate_interval]) +
            rate(memcached_process_system_cpu_seconds_total{%(cluster)s=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"}[$__rate_interval])
          ||| % { cluster: $._config.clusterLabel }), '{{instance}}') +
          g.stack,
        )
        .addPanel(
          g.panel('Memory') +
          g.queryPanel(perPod('memcached_current_bytes{' + $._config.clusterLabel + '=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"}'), '{{instance}}') +
          g.stack +
          { yaxes: g.yaxes('bytes') },
          // TODO add memcached_limit_bytes
        )
        .addPanel(
          g.panel('Items') +
          g.queryPanel(perPod('memcached_current_items{' + $._config.clusterLabel + '=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"}'), '{{instance}}') +
          g.stack,
        )
        .addPanel(
          g.panel('Current Connections') +
          g.queryPanel([
            perPod('memcached_current_connections{' + $._config.clusterLabel + '=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"}'),
            // Be conservative showing the lowest setting for max connections among all selected instances.
            'min(memcached_max_connections{' + $._config.clusterLabel + '=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"})',
          ], [
            '{{instance}}',
            'Max Connections (min setting across all instances)',
          ]) +
          {
            description: |||
              The dashed line is the lowest connection limit of the selected instances.

              At the limit, the exporter cannot read the stats. The line of that pod stops below the dashed line. Unreachable Instances shows these pods.
            |||,
            seriesOverrides: [{
              alias: 'Max Connections (min setting across all instances)',
              dashes: true,
              fill: 0,
            }],
          },
        )
      )
      .addRow(
        g.row('Network')
        .addPanel(
          g.panel('Bytes received') +
          g.queryPanel(perPod('rate(memcached_read_bytes_total{' + $._config.clusterLabel + '=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"}[$__rate_interval])'), '{{instance}}') +
          { yaxes: g.yaxes('Bps') },
        )
        .addPanel(
          g.panel('Bytes transmitted') +
          g.queryPanel(perPod('rate(memcached_written_bytes_total{' + $._config.clusterLabel + '=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"}[$__rate_interval])'), '{{instance}}') +
          { yaxes: g.yaxes('Bps') },
        )
      )
      .addRow(
        g.row('Memcached Info')
        .addPanel(
          g.panel('Memcached Info') +
          g.tablePanel([
            'count by (' + $._config.clusterLabel + ', namespace, job, version) (memcached_version{' + $._config.clusterLabel + '=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"})',
            'min by (' + $._config.clusterLabel + ', namespace, job, version) (memcached_uptime_seconds{' + $._config.clusterLabel + '=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"} * on (' + $._config.clusterLabel + ', namespace, job, instance) group_left (version) memcached_version{' + $._config.clusterLabel + '=~"$cluster", namespace=~"$namespace", job=~"$job", instance=~"$instance"})',
          ], {
            [$._config.clusterLabel]: { alias: 'Cluster' },
            job: { alias: 'Job' },
            namespace: { alias: 'Namespace' },
            version: { alias: 'Version' },
            'Value #A': { alias: 'Pods', decimals: 0 },
            'Value #B': { alias: 'Min Uptime', type: 'number', unit: 'dtdurations' },
          }) +
          { description: 'Counts the pods that the exporter could read at the end of the time range. A pod at the connection limit or down does not show.' },
        )
      )
      { editable: false },
  },
}
