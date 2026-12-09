local g = import './g.libsonnet';
local commonlib = import 'common-lib/common/main.libsonnet';

{
  new(this): {
    local signals = this.signals,
    // The application variable keeps the name it has always had, so its filter is added here
    // rather than through the signal group, whose variable would be named after the app label.
    local app(signal) = signal.withFilteringSelectorMixin('app=~"$application"'),
    // windows_exporter v0.31 reports the request queues without an app label. Their signals filter
    // those series by application through a join, so the selector keeps series with no app label.
    local queueApp(signal) = signal.withFilteringSelectorMixin('app=~"$application|"'),
    local tableLegend =
      g.panel.timeSeries.options.legend.withDisplayMode('table')
      + g.panel.timeSeries.options.legend.withPlacement('right')
      + g.panel.timeSeries.options.legend.withCalcs(['lastNotNull', 'max']),
    local minInterval = g.panel.timeSeries.queryOptions.withInterval('2m'),

    // Overview - Requests
    requests:
      signals.overview.requests.asTimeSeries()
      + commonlib.panels.requests.timeSeries.rate.stylize()
      + tableLegend,

    requestErrors:
      signals.overview.lockedErrors.asTimeSeries('Request errors')
      + signals.overview.notFoundErrors.asPanelMixin()
      + commonlib.panels.requests.timeSeries.errors.stylize()
      + g.panel.timeSeries.standardOptions.withUnit('errors/sec')
      + tableLegend,

    trafficSent:
      signals.overview.bytesSent.asTimeSeries()
      + commonlib.panels.network.timeSeries.traffic.stylize()
      + g.panel.timeSeries.standardOptions.withUnit('Bps')
      + tableLegend,

    trafficReceived:
      signals.overview.bytesReceived.asTimeSeries()
      + commonlib.panels.network.timeSeries.traffic.stylize()
      + g.panel.timeSeries.standardOptions.withUnit('Bps')
      + tableLegend,

    filesSent:
      signals.overview.filesSent.asTimeSeries()
      + commonlib.panels.generic.timeSeries.base.stylize()
      + minInterval
      + tableLegend,

    filesReceived:
      signals.overview.filesReceived.asTimeSeries()
      + commonlib.panels.generic.timeSeries.base.stylize()
      + minInterval
      + tableLegend,

    currentConnections:
      signals.overview.currentConnections.asTimeSeries()
      + commonlib.panels.generic.timeSeries.base.stylize()
      + minInterval
      + tableLegend,

    attemptedConnections:
      signals.overview.connectionAttempts.asTimeSeries()
      + commonlib.panels.generic.timeSeries.base.stylize()
      + minInterval
      + tableLegend,

    // Server Cache Panels
    fileCacheHitRatio:
      signals.cache.fileCacheHitRatio.asTimeSeries()
      + commonlib.panels.generic.timeSeries.percentage.stylize()
      + minInterval
      + tableLegend,

    uriCacheHitRatio:
      signals.cache.uriCacheHitRatio.asTimeSeries()
      + commonlib.panels.generic.timeSeries.percentage.stylize()
      + minInterval
      + tableLegend,

    metadataCacheHitRatio:
      signals.cache.metadataCacheHitRatio.asTimeSeries()
      + commonlib.panels.generic.timeSeries.percentage.stylize()
      + minInterval
      + tableLegend,

    outputCacheHitRatio:
      signals.cache.outputCacheHitRatio.asTimeSeries()
      + commonlib.panels.generic.timeSeries.percentage.stylize()
      + minInterval
      + tableLegend,

    // Application Panels
    workerRequests:
      app(signals.applications.workerRequests).asTimeSeries()
      + commonlib.panels.requests.timeSeries.rate.stylize()
      + tableLegend,

    workerRequestErrors:
      app(signals.applications.workerRequestErrors).asTimeSeries()
      + commonlib.panels.requests.timeSeries.errors.stylize()
      + g.panel.timeSeries.fieldConfig.defaults.custom.withStacking({ mode: 'normal' })
      + tableLegend,

    requestQueueSize:
      queueApp(signals.applications.requestQueueSize).asTimeSeries()
      + commonlib.panels.generic.timeSeries.base.stylize()
      + tableLegend,

    requestQueueOldestAge:
      queueApp(signals.applications.requestQueueOldestAge).asTimeSeries()
      + commonlib.panels.generic.timeSeries.base.stylize()
      + tableLegend,

    requestQueueRejections:
      queueApp(signals.applications.requestQueueRejections).asTimeSeries()
      + commonlib.panels.requests.timeSeries.errors.stylize()
      + tableLegend,

    websocketConnectionAttempts:
      app(signals.applications.websocketConnectionAttempts).asTimeSeries()
      + commonlib.panels.generic.timeSeries.base.stylize()
      + minInterval
      + tableLegend,

    websocketConnectionSuccessRate:
      app(signals.applications.websocketConnectionSuccessRate).asTimeSeries()
      + commonlib.panels.generic.timeSeries.percentage.stylize()
      + minInterval
      + tableLegend,

    currentWorkerThreads:
      app(signals.applications.currentWorkerThreads).asTimeSeries()
      + commonlib.panels.generic.timeSeries.base.stylize()
      + tableLegend,

    workerThreadPoolUtilization:
      app(signals.applications.threadPoolUtilization).asTimeSeries()
      + commonlib.panels.generic.timeSeries.percentage.stylize()
      + tableLegend,

    currentWorkerProcesses:
      app(signals.applications.currentWorkerProcesses).asTimeSeries()
      + commonlib.panels.generic.timeSeries.base.stylize()
      + tableLegend,

    workerProcessFailures:
      app(signals.applications.workerProcessFailures).asTimeSeries()
      + commonlib.panels.generic.timeSeries.base.stylize()
      + minInterval
      + tableLegend,

    workerProcessStartupFailures:
      app(signals.applications.workerProcessStartupFailures).asTimeSeries()
      + commonlib.panels.generic.timeSeries.base.stylize()
      + minInterval
      + tableLegend,

    workerProcessShutdownFailures:
      app(signals.applications.workerProcessShutdownFailures).asTimeSeries()
      + commonlib.panels.generic.timeSeries.base.stylize()
      + minInterval
      + tableLegend,

    workerProcessPingFailures:
      app(signals.applications.workerProcessPingFailures).asTimeSeries()
      + commonlib.panels.generic.timeSeries.base.stylize()
      + minInterval
      + tableLegend,

    workerFileCacheHitRatio:
      app(signals.applications.workerFileCacheHitRatio).asTimeSeries()
      + commonlib.panels.generic.timeSeries.percentage.stylize()
      + minInterval
      + tableLegend,

    workerUriCacheHitRatio:
      app(signals.applications.workerUriCacheHitRatio).asTimeSeries()
      + commonlib.panels.generic.timeSeries.percentage.stylize()
      + minInterval
      + tableLegend,

    workerMetadataCacheHitRatio:
      app(signals.applications.workerMetadataCacheHitRatio).asTimeSeries()
      + commonlib.panels.generic.timeSeries.percentage.stylize()
      + minInterval
      + tableLegend,

    workerOutputCacheHitRatio:
      app(signals.applications.workerOutputCacheHitRatio).asTimeSeries()
      + commonlib.panels.generic.timeSeries.percentage.stylize()
      + minInterval
      + tableLegend,
  },
}
