// Signals for the Microsoft IIS overview dashboard, per server. The server caches have no site label.
function(this)
  local server = '{{%s}}' % this.instanceLabel;
  {
    filteringSelector: this.filteringSelector,
    groupLabels: this.groupLabels,
    instanceLabels: this.instanceLabels,
    enableLokiLogs: this.enableLokiLogs,
    aggLevel: 'instance',
    aggFunction: 'sum',
    discoveryMetric: {
      prometheus: 'windows_iis_requests_total',
      prometheus_pre_0_32: self.prometheus,
    },
    legendCustomTemplate: server,
    signals: {
      // Raw: a ratio of two counters' rates.
      fileCacheHitRatio: {
        name: 'File cache hit ratio',
        type: 'raw',
        description: 'Share of file cache lookups on each server that found the file in the user-mode file cache.',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: 'sum by (%(agg)s) (rate(windows_iis_server_file_cache_hits_total{%(queriesSelector)s}[%(interval)s])) / (sum by (%(agg)s) (rate(windows_iis_server_file_cache_queries_total{%(queriesSelector)s}[%(interval)s])) > 0) * 100',
          },
        },
      },

      // Raw: a ratio of two counters' rates.
      uriCacheHitRatio: {
        name: 'URI cache hit ratio',
        type: 'raw',
        description: 'Share of URI cache lookups on each server that found the URI in the kernel-mode and user-mode caches.',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: 'sum by (%(agg)s) (rate(windows_iis_server_uri_cache_hits_total{%(queriesSelector)s}[%(interval)s])) / (sum by (%(agg)s) (rate(windows_iis_server_uri_cache_queries_total{%(queriesSelector)s}[%(interval)s])) > 0) * 100',
          },
        },
      },

      // Raw: a ratio of two counters' rates.
      metadataCacheHitRatio: {
        name: 'Metadata cache hit ratio',
        type: 'raw',
        description: 'Share of metadata cache lookups on each server that found the metadata in the cache, across all application pools.',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: 'sum by (%(agg)s) (rate(windows_iis_worker_metadata_cache_hits_total{%(queriesSelector)s}[%(interval)s])) / (sum by (%(agg)s) (rate(windows_iis_worker_metadata_cache_queries_total{%(queriesSelector)s}[%(interval)s])) > 0) * 100',
          },
        },
      },

      // Raw: a ratio of two counters' rates.
      outputCacheHitRatio: {
        name: 'Output cache hit ratio',
        type: 'raw',
        description: 'Share of output cache lookups on each server that found the response in the cache.',
        unit: 'percent',
        sources: {
          prometheus: {
            expr: 'sum by (%(agg)s) (rate(windows_iis_server_output_cache_hits_total{%(queriesSelector)s}[%(interval)s])) / (sum by (%(agg)s) (rate(windows_iis_server_output_cache_queries_total{%(queriesSelector)s}[%(interval)s])) > 0) * 100',
          },
        },
      },
    },
  }
