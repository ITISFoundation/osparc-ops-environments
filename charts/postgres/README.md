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

The `postgres` release is restored by recreating its cluster in recovery mode:

1. stop the clients writing to the database
2. merge the recovery values below into the `cluster:` block of `values.yaml.gotmpl`
3. delete the cluster: `kubectl delete clusters.postgresql.cnpg.io postgres --namespace postgres`
4. `make --directory charts helmfile-diff RELEASE=postgres`, then `helmfile-apply`
5. once the cluster is ready, check the data and run `create-backup`

```yaml
cluster:
  mode: recovery
  cluster:
    plugins:
      - name: barman-cloud.cloudnative-pg.io
        parameters:
          serverName: postgres-2 # where the restored cluster writes its backups
  recovery:
    method: plugin
    clusterName: postgres # where the restore reads from
    pluginConfiguration:
      name: barman-cloud.cloudnative-pg.io
      parameters:
        barmanObjectName: postgres-backups
    objectStore:
      create: false
    secret:
      create: false # the existing ObjectStore carries the credentials
    # pitrTarget:
    #   time: "2026-12-25T10:30:36Z"
```

Which backup is restored:

| `pitrTarget.time` | base backup | recovered state |
| --- | --- | --- |
| unset | latest | latest archived WAL |
| a time | latest completed before it | that time |
| `stoppedAt` of a backup (printed by `create-backup`) | that backup | end of that backup |

Gotchas:
- never restores in place: the cluster must be deleted and recreated
- `helmfile-destroy` deletes the whole `postgres` namespace; delete only the cluster
- every restore writes to a new `serverName` (`postgres-2`, `postgres-3`, ...):
  the archive it reads from must stay untouched
- `recovery.clusterName` is the `serverName` the current cluster writes to
  (`postgres` before the first restore); the chart ignores `serverName` under
  `recovery.pluginConfiguration.parameters`
- keep the recovery values after the restore; they only act when the cluster
  is created. A cluster created without them writes to the used `serverName`
  `postgres`, where WAL archiving fails with `Expected empty archive`, so it
  takes no backups
- restoring from a `Backup` resource (`recovery.method: backup`) does not work
  with backups taken by the plugin
- the PostgreSQL major version must match the backup
- deleting the cluster deletes its generated secrets (`postgres-app`,
  `postgres-superuser`); the restore recreates them with new passwords, so
  clients must read the new `postgres-app`
- the 30-day retention only cleans the current `serverName`; delete old ones by hand

Sources:
- https://cloudnative-pg.io/plugin-barman-cloud/docs/usage/#restoring-a-cluster
- https://cloudnative-pg.io/docs/1.31/recovery#recovery-from-an-object-store-with-the-barman-cloud-plugin
- https://cloudnative-pg.io/docs/1.31/recovery#point-in-time-recovery-pitr
- https://cloudnative-pg.io/docs/1.31/recovery#recovery-targets
- https://github.com/cloudnative-pg/charts/blob/cluster-v0.9.0/charts/cluster/values.yaml
- https://github.com/cloudnative-pg/charts/blob/cluster-v0.9.0/charts/cluster/templates/_external_clusters.tpl
