local g = import './g.libsonnet';
local logslib = import 'logs-lib/logs/main.libsonnet';

{
  local root = self,
  new(this)::
    local prefix = this.config.dashboardNamePrefix;
    local links = this.grafana.links;
    local tags = this.config.dashboardTags;
    local uid = g.util.string.slugify(this.config.uid);
    local applicationVars = this.signals.applications;
    local annotations = this.grafana.annotations;
    local refresh = this.config.dashboardRefresh;
    local period = this.config.dashboardPeriod;
    local timezone = this.config.dashboardTimezone;

    {
      // Microsoft IIS overview dashboard
      'microsoft-iis-overview.json':
        g.dashboard.new(prefix + ' overview')
        + g.dashboard.withDescription('Dashboard providing an overview of Microsoft IIS performance.')
        + g.dashboard.withPanels(
          g.util.panel.resolveCollapsedFlagOnRows(
            g.util.grid.wrapPanels(
              [
                this.grafana.rows.overviewCollection,
                this.grafana.rows.overviewAlerts,
                this.grafana.rows.overviewRequests,
                this.grafana.rows.overviewTraffic,
                this.grafana.rows.overviewConnections,
                this.grafana.rows.overviewCache,
              ]
            )
          ),
          setPanelIDs=false
        )
        + root.applyCommon(
          this.signals.overview.getVariablesMultiChoice(),
          uid + '_overview',
          tags,
          links { microsoftIISOverview+:: {} },
          annotations,
          timezone,
          refresh,
          period
        ),

      // Microsoft IIS applications dashboard
      'microsoft-iis-applications.json':
        g.dashboard.new(prefix + ' applications')
        + g.dashboard.withDescription('Dashboard providing detailed application performance metrics for Microsoft IIS.')
        + g.dashboard.withPanels(
          g.util.panel.resolveCollapsedFlagOnRows(
            g.util.grid.wrapPanels(
              [
                this.grafana.rows.applicationsRequests,
                this.grafana.rows.applicationsRequestQueue,
                this.grafana.rows.applicationsWebsocket,
                this.grafana.rows.applicationsWorkerProcesses,
                this.grafana.rows.applicationsCache,
              ]
            )
          ),
          setPanelIDs=false
        )
        + root.applyCommon(
          applicationVars.getVariablesMultiChoice() + [
            // Saved links that set var-application need this variable to keep the name application.
            // The signal group's variable would be named app, after its label.
            g.dashboard.variable.query.new('application')
            + g.dashboard.variable.query.withDatasourceFromVariable(applicationVars.getVariablesDatasource())
            + g.dashboard.variable.query.queryTypes.withLabelValues('app', 'windows_iis_current_application_pool_state{%s}' % applicationVars.getVariables().queriesSelector)
            + g.dashboard.variable.query.generalOptions.withLabel('Application')
            + g.dashboard.variable.query.selectionOptions.withMulti(true)
            + g.dashboard.variable.query.selectionOptions.withIncludeAll(true, '.+')
            + g.dashboard.variable.query.refresh.onLoad()
            + g.dashboard.variable.query.refresh.onTime(),
          ],
          uid + '_applications',
          tags,
          links { microsoftIISApplications+:: {} },
          annotations,
          timezone,
          refresh,
          period
        ),
    }
    +
    if this.config.enableLokiLogs then
      {
        'microsoft-iis-logs.json':
          logslib.new(
            prefix + ' logs',
            datasourceName='loki_datasource',
            datasourceRegex='',
            filterSelector=this.config.logsFilteringSelector,
            labels=this.config.logsGroupLabels + this.config.logsInstanceLabels + this.config.extraLogLabels,
            formatParser=null,
            showLogsVolume=this.config.showLogsVolume,
            logsVolumeGroupBy=this.config.logsVolumeGroupBy,
            extraFilters=this.config.logsExtraFilters,
            customAllValue=this.config.customAllValue,
          )
          {
            dashboards+:
              {
                logs+:
                  root.applyCommon(super.logs.templating.list, uid=uid + '-logs', tags=tags, links=links { logs+:: {} }, annotations=annotations, timezone=timezone, refresh=refresh, period=period),
              },
            panels+:
              {
                logs+:
                  g.panel.logs.options.withEnableLogDetails(true)
                  + g.panel.logs.options.withShowTime(false)
                  + g.panel.logs.options.withWrapLogMessage(false),
              },
            variables+: {
              toArray+: [
                this.signals.overview.getVariablesDatasource() { hide: 2 },
              ],
            },
          }.dashboards.logs,
      } else {},

  applyCommon(vars, uid, tags, links, annotations, timezone, refresh, period):
    g.dashboard.withTags(tags)
    + g.dashboard.withUid(uid)
    + g.dashboard.withLinks(std.objectValues(links))
    + g.dashboard.withTimezone(timezone)
    + g.dashboard.withEditable(false)
    + g.dashboard.withRefresh(refresh)
    + g.dashboard.time.withFrom(period)
    + g.dashboard.withVariables(vars)
    + g.dashboard.withAnnotations(std.objectValues(annotations)),
}
