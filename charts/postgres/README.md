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

Stop the clients writing to the database, then:

```bash
make --directory charts/postgres restore                                    # latest state
make --directory charts/postgres restore RESTORE_TIME=2026-12-25T10:30:36Z  # point in time
```

It deletes the cluster, recreates it from the backups, waits until it is ready
and archiving, and takes a base backup. It changes nothing in the kubernetes
cluster besides the postgres release.

Which backup is restored:

| `RESTORE_TIME` | base backup | recovered state |
| --- | --- | --- |
| unset | latest | latest archived WAL |
| a time | latest completed before it | that time |
| `stoppedAt` of a backup (printed by `create-backup`) | that backup | end of that backup |

How it works: the backup plugin refuses to archive into a used `serverName`, so
every restore writes to a new one (`postgres-<UTC timestamp>`) and reads from
the previous one. `restore` syncs the release once with the extra values in
`manual-operations/values.restore.yaml.template`. The running cluster carries
its `serverName`; every deploy of the release reads it from there, so after a
restore the normal helmfile workflow continues unchanged. The first
`helmfile-diff` after a restore shows `bootstrap` going back from `recovery`
to `initdb`; the operator ignores `bootstrap` on a running cluster.

Gotchas:
- runs against the kubernetes cluster that kubectl points at; deploys render
  the `serverName` from that cluster too, so kubectl must point at the target
- the base backup at the end is needed: the new `serverName` holds no base
  backup until then, and the `ScheduledBackup` only backs up immediately when
  it is created, not when the cluster is
- a time before the latest restore lives in an older `serverName`: pass it as
  `RESTORE_FROM_SERVER_NAME` (bucket prefixes are the `serverName`s; the original is `postgres`)
- without a running cluster (an interrupted `restore`, `helmfile-destroy`, a
  rebuilt kubernetes cluster) `restore` stops and asks for `RESTORE_FROM_SERVER_NAME`: the newest
  `postgres-<UTC timestamp>` prefix in the bucket (s3manager lists them), or
  `postgres` if the cluster was never restored. An older prefix restores an
  older state without any error. Until then a deployed cluster archives into a
  used `serverName`, fails with `Expected empty archive` and takes no backups
- a `RESTORE_FROM_SERVER_NAME` that is not in the bucket fails only after the cluster
  is deleted; rerun with the right one
- deleting the cluster deletes its generated secrets (`postgres-app`,
  `postgres-superuser`); the restore recreates them with new passwords, so
  clients must read the new `postgres-app`
- the PostgreSQL major version must match the backup
- the 30-day retention only cleans the current `serverName`; delete old ones by hand
- restoring from a `Backup` resource (`recovery.method: backup`) does not work
  with backups taken by the plugin

Sources:
- https://cloudnative-pg.io/plugin-barman-cloud/docs/usage/#restoring-a-cluster
- https://cloudnative-pg.io/docs/1.31/recovery#recovery-from-an-object-store-with-the-barman-cloud-plugin
- https://cloudnative-pg.io/docs/1.31/recovery#point-in-time-recovery-pitr
- https://cloudnative-pg.io/docs/1.31/recovery#recovery-targets
- https://cloudnative-pg.io/docs/1.31/backup#scheduled-backups
