# ArgoCD Mixin

The ArgoCD mixin is a set of configurable Grafana dashboards and alerts.

The ArgoCD mixin contains the following dashboards:

- ArgoCD

and the following alerts:

- ArgoAppOutOfSync
- ArgoAppSyncFailed
- ArgoAppMissing

## ArgoCD Dashboard Overview
ArgoCD dashbaord provides details on the overall status of the ArgoCD applications including the health status and sync status. The dashboard includes visualizations for git requests, K8s API activity and overall cluster stats. Th dashbaord also has visualization for individual components of ArgoCD like RepoServer and Server 

#TODO screenshots

## Alerts Overview
- ArgoAppOutOfSync: An ArgoCD application has status OutOfSync.
- ArgoAppSyncFailed: An unsuccessful sync was observed in the last five minutes, with a one-minute pending period. This is a recent-event alert, not the application's current operation phase. A later successful sync does not erase failures still in that window.
- ArgoAppMissing: An ArgoCD application has status missing.

## How sync failures are detected
The alert checks for increases in `argocd_app_sync_total` over five minutes. A failed sync can create a new phase series that starts at 1. The alert also counts a positive series that was absent five minutes ago if `argocd_app_info` was already present for the same `job` and `instance` then.

This check avoids treating existing counts on a newly discovered target as fresh failures. It can miss a first failure without target history or report an old count if only the counter disappears and returns.

## Tools
To use them, you need to have `mixtool` and `jsonnetfmt` installed. If you have a working Go development environment, it's easiest to run the following:

```bash
$ go get github.com/monitoring-mixins/mixtool/cmd/mixtool
$ go get github.com/google/go-jsonnet/cmd/jsonnetfmt
```

You can then build a directory `dashboard_out` with the JSON dashboard files for Grafana:

```bash
$ make build
```

For more advanced uses of mixins, see [Prometheus Monitoring Mixins docs](https://github.com/monitoring-mixins/docs).