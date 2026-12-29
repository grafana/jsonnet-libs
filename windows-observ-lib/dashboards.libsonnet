local g = import './g.libsonnet';
local commonlib = import 'common-lib/common/main.libsonnet';
local logslib = import 'github.com/grafana/jsonnet-libs/logs-lib/logs/main.libsonnet';
{
  local root = self,
  new(this):
    local prefix = this.config.dashboardNamePrefix;
    local links = this.grafana.links;
    local tags = this.config.dashboardTags;
    local uid = g.util.string.slugify(this.config.uid);
    // Applies the datasource regex keys to every Prometheus and Loki datasource variable.
    local datasourceRegexes = {
      prometheus: this.config.prometheusDatasourceRegex,
      loki: this.config.lokiDatasourceRegex,
    };
    local withDatasourceRegex(list) = [
      if v.type == 'datasource' && std.objectHas(datasourceRegexes, v.query)
      then v { regex: datasourceRegexes[v.query] }
      else v
      for v in list
    ];
    local vars = {
      multiInstance: withDatasourceRegex(this.signals.system.getVariablesMultiChoice()),
      singleInstance: withDatasourceRegex(this.signals.system.getVariablesSingleChoice()),
      datasources: this.signals.system.getVariables().datasources,
    };
    local annotations = this.grafana.annotations;
    local refresh = this.config.dashboardRefresh;
    local period = this.config.dashboardPeriod;
    local timezone = this.config.dashboardTimezone;
    local panels = this.grafana.panels;
    local stat = g.panel.stat;
    {
      fleet:
        local title = prefix + 'Windows fleet overview';
        g.dashboard.new(title)
        + g.dashboard.withPanels(
          g.util.grid.wrapPanels(
            [
              panels.fleetOverviewTable { gridPos+: { w: 24, h: 16 } },
              panels.cpuUsageTopk { gridPos+: { w: 24 } },
              panels.memoryUsageTopKPercent { gridPos+: { w: 24 } },
              panels.diskIOutilPercentTopK { gridPos+: { w: 12 } },
              panels.diskUsagePercentTopK { gridPos+: { w: 12 } },
              panels.networkErrorsAndDroppedPerSecTopK { gridPos+: { w: 24 } },
            ], 12, 7
          ),
          setPanelIDs=false
        )
        // hide link to self
        + root.applyCommon(vars.multiInstance, uid + '-fleet', tags, links { backToFleet+:: {}, backToOverview+:: {} }, annotations, timezone, refresh, period),
      overview: g.dashboard.new(prefix + 'Windows overview')
                + g.dashboard.withPanels(
                  g.util.grid.wrapPanels(
                    [
                      g.panel.row.new('Overview'),
                      panels.uptime,
                      panels.hostname,
                      panels.osVersion,
                      panels.osInfo,
                      panels.cpuCount,
                      panels.memoryTotalBytes,
                      panels.memoryPageTotalBytes,
                      panels.diskTotalC,
                      g.panel.row.new('CPU'),
                      panels.cpuUsageStat { gridPos+: { w: 6, h: 6 } },
                      panels.cpuUsageTs { gridPos+: { w: 18, h: 6 } },
                      g.panel.row.new('Memory'),
                      panels.memoryUsageStatPercent { gridPos+: { w: 6, h: 6 } },
                      panels.memoryUsageTsBytes { gridPos+: { w: 18, h: 6 } },
                      g.panel.row.new('Disk'),
                      panels.diskIOBytesPerSec { gridPos+: { w: 12, h: 8 } },
                      panels.diskUsage { gridPos+: { w: 12, h: 8 } },
                      g.panel.row.new('Network'),
                      panels.networkUsagePerSec { gridPos+: { w: 12, h: 8 } },
                      panels.networkErrorsAndDroppedPerSec { gridPos+: { w: 12, h: 8 } },
                    ], 6, 2
                  ),
                  setPanelIDs=false
                )
                + root.applyCommon(vars.singleInstance, uid + '-overview', tags, links { backToOverview+:: {} }, annotations, timezone, refresh, period),

      system: g.dashboard.new(prefix + 'Windows CPU and system')
              + g.dashboard.withPanels(
                g.util.grid.wrapPanels(
                  [
                    g.panel.row.new('System'),
                    panels.cpuUsageStat { gridPos+: { w: 6, h: 6 } },
                    panels.cpuUsageTs { gridPos+: { w: 9, h: 6 } },
                    panels.cpuUsageByMode { gridPos+: { w: 9, h: 6 } },
                    panels.cpuQueue,
                    panels.systemContextSwitchesAndInterrupts,
                    g.panel.row.new('Time'),
                    panels.osTimezone { gridPos+: { w: 3, h: 4 } },
                    panels.timeNtpStatus { gridPos+: { w: 21, h: 4 } },
                    panels.timeNtpDelay { gridPos+: { w: 24, h: 7 } },
                  ], 12, 7
                ),
                setPanelIDs=false
              )
              + root.applyCommon(vars.singleInstance, uid + '-system', tags, links, annotations, timezone, refresh, period),

      disks: g.dashboard.new(prefix + 'Windows disks and filesystems')
             + g.dashboard.withPanels(
               g.util.grid.wrapPanels(
                 [
                   g.panel.row.new('Disk'),
                   panels.diskFreeTs,
                   panels.diskUsage,
                   panels.diskIOBytesPerSec,
                   panels.diskIOps,
                   panels.diskIOWaitTime,
                   panels.diskQueue,
                 ], 12, 8
               ),
               setPanelIDs=false
             )
             + root.applyCommon(vars.singleInstance, uid + '-disks', tags, links, annotations, timezone, refresh, period),
    }
    +

    (if this.config.enableLokiLogs then
       {
         logs:
           logslib.new(
             prefix + 'Windows logs',
             datasourceName=vars.datasources.loki.name,
             datasourceRegex=this.config.lokiDatasourceRegex,
             filterSelector=this.config.logsFilteringSelector,
             labels=this.config.logsGroupLabels + this.config.logsInstanceLabels + this.config.extraLogLabels,
             formatParser='json',
             showLogsVolume=this.config.showLogsVolume,
             logsVolumeGroupBy=this.config.logsVolumeGroupBy,
             extraFilters=this.config.logsExtraFilters,
             customAllValue=this.config.customAllValue,
           )
           {
             dashboards+:
               {
                 logs+:
                   // reference to self, already generated variables, to keep them, but apply other common data in applyCommon
                   root.applyCommon(withDatasourceRegex(super.logs.templating.list), uid=uid + '-logs', tags=tags, links=links, annotations=annotations, timezone=timezone, refresh=refresh, period=period),
               },
             panels+:
               {
                 // modify log panel
                 logs+:
                   g.panel.logs.options.withEnableLogDetails(true)
                   + g.panel.logs.options.withShowTime(false)
                   + g.panel.logs.options.withWrapLogMessage(false),
               },
             variables+: {
               // add prometheus datasource for annotations processing
               toArray+: [
                 vars.datasources.prometheus { hide: 2 },
               ],
             },
           }.dashboards.logs,
       } else {})
    +
    (if this.config.enableADDashboard then
       {
         local adVariables = commonlib.variables.new(
           this.config.filteringSelector,
           this.config.groupLabels,
           this.config.instanceLabels,
           varMetric='windows_ad_directory_service_threads',
           enableLokiLogs=this.config.enableLokiLogs,
           // override to null to force more precise alert's panel filter
           customAllValue=null,
         ),
         activedirectory:
           local title = prefix + 'Windows Active Directory overview';
           g.dashboard.new(title)
           + g.dashboard.withPanels(
             g.util.grid.wrapPanels(
               [
                 panels.replicationPendingOperations { gridPos+: { w: 6, h: 3 } },
                 panels.directoryServiceThreads { gridPos+: { w: 6, h: 3 } },
                 panels.alertsPanel { gridPos+: { w: 12, h: 6 } },
                 panels.replicationPendingSynchronizations { gridPos+: { w: 12, h: 3 } },
                 panels.ldapBindRequests { gridPos+: { w: 12 } },
                 panels.ldapOperations { gridPos+: { w: 12, h: 6 } },
                 panels.bindOperationsOverview { gridPos+: { w: 24 } },
                 panels.intrasiteReplicationTraffic { gridPos+: { w: 12 } },
                 panels.intersiteReplicationTraffic { gridPos+: { w: 12 } },
                 panels.inboundReplicationUpdates { gridPos+: { w: 24 } },
                 panels.databaseOperationsOverview { gridPos+: { w: 12 } },
                 panels.databaseOperations { gridPos+: { w: 12 } },
               ], 12, 6
             ),
             setPanelIDs=false
           )
           + root.applyCommon(vars.multiInstance, uid, tags, links, annotations, timezone, refresh, period)
           //override variables
           + g.dashboard.withVariables(withDatasourceRegex(adVariables.multiInstance)),
       } else {}),
  applyCommon(vars, uid, tags, links, annotations, timezone, refresh, period):
    g.dashboard.withTags(tags)
    + g.dashboard.withUid(uid)
    + g.dashboard.withLinks(std.objectValues(links))
    + g.dashboard.withTimezone(timezone)
    + g.dashboard.withEditable(false)
    + g.dashboard.withRefresh(refresh)
    + g.dashboard.time.withFrom(period)
    + g.dashboard.withVariables(vars)
    + g.dashboard.withAnnotations(std.filter(function(a) a != {}, std.objectValues(annotations))),
}
