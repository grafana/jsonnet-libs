{
  new(this):
    (import './overview.libsonnet').new(this) +
    (import './instance.libsonnet').new(this) +
    (import './replicaset.libsonnet').new(this) +
    (import './cluster.libsonnet').new(this),
}
