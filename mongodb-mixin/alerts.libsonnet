{
  new(this): {
    local instanceLabel = this.config.instanceLabels[std.length(this.config.instanceLabels) - 1],
    local groupLabel = this.config.groupLabels[std.length(this.config.groupLabels) - 1],
    local signals = this.signals.alerts,
    groups+: [
      {
        name: 'MongodbAlerts',
        rules: [
          {
            alert: 'MongodbDown',
            expr: '(%s) == 0' % signals.mongodbUp.asRuleExpression(),
            'for': '5m',
            labels: { severity: 'critical' },
            annotations: {
              summary: 'MongoDB instance is down.',
              description: 'MongoDB instance {{ $labels.%s }} is down.' % instanceLabel,
            },
          },
          {
            alert: 'MongodbReplicaMemberUnhealthy',
            expr: '(%s) == 0' % signals.replicaMemberHealth.asRuleExpression(),
            'for': '5m',
            labels: { severity: 'critical' },
            annotations: {
              summary: 'MongoDB replica member is unhealthy.',
              description: 'MongoDB replica set member {{ $labels.member_idx }} is unhealthy, as reported by {{ $labels.%s }}.' % instanceLabel,
            },
          },
          {
            alert: 'MongodbReplicationLag',
            expr: '(%s) > %s' % [
              signals.secondaryReplicationLag.asRuleExpression(),
              this.config.alertsCriticalReplicationLag,
            ],
            'for': '5m',
            labels: { severity: 'critical' },
            annotations: {
              summary: 'MongoDB replication lag is exceeding the threshold.',
              description: 'MongoDB replication lag is more than %ss (instance {{ $labels.%s }}).' % [
                this.config.alertsCriticalReplicationLag,
                instanceLabel,
              ],
            },
          },
          {
            alert: 'MongodbReplicationHeadroom',
            expr: '(%s) <= 0' % signals.replicationHeadroom.asRuleExpression(),
            'for': '5m',
            labels: { severity: 'critical' },
            annotations: {
              summary: 'MongoDB replication headroom has run out.',
              description: 'The oplog window of replica set {{ $labels.set }} in {{ $labels.%s }} is shorter than the time its furthest-behind secondary is behind the primary.' % groupLabel,
            },
          },
          {
            alert: 'MongodbNumberCursorsOpen',
            expr: '(%s) > %s' % [
              signals.cursorsOpenTotal.asRuleExpression(),
              this.config.alertsWarningCursorsOpen,
            ],
            'for': '2m',
            labels: { severity: 'warning' },
            annotations: {
              summary: 'MongoDB number of cursors open too high.',
              description: 'Too many cursors opened by MongoDB for clients (> %s) on {{ $labels.%s }}.' % [
                this.config.alertsWarningCursorsOpen,
                instanceLabel,
              ],
            },
          },
          {
            alert: 'MongodbCursorsTimeouts',
            expr: '(%s) > %s' % [
              signals.cursorTimeouts.asRuleExpression(),
              this.config.alertsWarningCursorsTimeouts,
            ],
            'for': '2m',
            labels: { severity: 'warning' },
            annotations: {
              summary: 'MongoDB cursors timeouts are exceeding the threshold.',
              description: 'More than %s cursors a minute are timing out on {{ $labels.%s }}.' % [
                this.config.alertsWarningCursorsTimeouts,
                instanceLabel,
              ],
            },
          },
          {
            alert: 'MongodbTooManyConnections',
            expr: '(%s) > %s' % [
              signals.connectionUtilization.asRuleExpression(),
              this.config.alertsWarningConnectionUtilization,
            ],
            'for': '2m',
            labels: { severity: 'warning' },
            annotations: {
              summary: 'MongoDB has too many connections.',
              description: 'Too many connections to MongoDB instance {{ $labels.%s }} (> %s%%).' % [
                instanceLabel,
                this.config.alertsWarningConnectionUtilization,
              ],
            },
          },
          {
            alert: 'MongodbReadRequestsQueueingUp',
            expr: '(%s) > 0' % signals.readQueueDelta.asRuleExpression(),
            'for': '5m',
            labels: { severity: 'warning' },
            annotations: {
              summary: 'MongoDB read requests are queueing up.',
              description: 'MongoDB read requests are queueing up on {{ $labels.%s }}.' % instanceLabel,
            },
          },
          {
            alert: 'MongodbWriteRequestsQueueingUp',
            expr: '(%s) > 0' % signals.writeQueueDelta.asRuleExpression(),
            'for': '5m',
            labels: { severity: 'warning' },
            annotations: {
              summary: 'MongoDB write requests are queueing up.',
              description: 'MongoDB write requests are queueing up on {{ $labels.%s }}.' % instanceLabel,
            },
          },
        ],
      },
    ],
  },
}
