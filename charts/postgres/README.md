# postgres

## Backup

```bash
make --directory charts/postgres create-backup
```

Gotchas:
- runs against postgres running on kubernetes cluster that kubectl points at
- backups do not include the Kubernetes secrets of the PostgreSQL users

Sources:
- https://cloudnative-pg.io/plugin-barman-cloud/docs/usage/#performing-a-base-backup
- https://cloudnative-pg.io/docs/1.31/backup#on-demand-backups

## Restore

Deploy the `cluster` chart under a new name in recovery mode:

```yaml
cluster:
  fullnameOverride: postgres-restore
  mode: recovery
  recovery:
    method: plugin
    clusterName: postgres
    pluginConfiguration:
      name: barman-cloud.cloudnative-pg.io
      parameters:
        serverName: postgres
        barmanObjectName: postgres-backups
    objectStore:
      create: false
    # pitrTarget:
    #   time: "2026-12-24T10:00:00Z"
```

Gotchas:
- never restores in place: it always creates a new cluster
- the PostgreSQL major version must match the backup
- the network policies only cover the `postgres` pods, so the new cluster needs
  its own access to S3 and the operator
- if the restored cluster takes backups, give it a different `serverName`,
  otherwise its WALs mix with the source cluster's

Sources:
- https://cloudnative-pg.io/plugin-barman-cloud/docs/usage/#restoring-a-cluster
- https://cloudnative-pg.io/docs/1.31/recovery#recovery-from-an-object-store-with-the-barman-cloud-plugin
- https://cloudnative-pg.io/docs/1.31/recovery#point-in-time-recovery-pitr
- https://github.com/cloudnative-pg/charts/blob/cluster-v0.9.0/charts/cluster/values.yaml
