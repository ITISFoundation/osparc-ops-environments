# postgres

Backups and restores require `envsubst` on `PATH`. Check that
kubectl and `.config.location` refer to the same deployment.

## Backup

```bash
make --directory charts/postgres create-manual-backup BACKUP_PURPOSE="before upgrading metabase"
```

The purpose is kept as the annotation `app.simcore.io/backup-purpose` on the
`Backup` resource:

```bash
kubectl get backups.postgresql.cnpg.io --namespace postgres \
  -o custom-columns='NAME:.metadata.name,PURPOSE:.metadata.annotations.app\.simcore\.io/backup-purpose'
```

Gotchas:
- runs against postgres running on kubernetes cluster that kubectl points at
- backups do not include the Kubernetes secrets of the PostgreSQL users
- backups can stay `started`/`pending` when WAL archiving fails; check
  `kubectl describe clusters.postgresql.cnpg.io postgres --namespace postgres`
  for `ContinuousArchiving` and the `plugin-barman-cloud` container logs of the
  instance pod. `Expected empty archive` means the new cluster is trying to
  write to an occupied WAL archive. Keep that archive for recovery and choose
  an unused `POSTGRES_BACKUP_SERVER_NAME` for the new cluster.

Sources:
- https://cloudnative-pg.io/plugin-barman-cloud/docs/usage/#performing-a-base-backup
- https://cloudnative-pg.io/docs/1.31/backup#on-demand-backups

## Restore

`restore-backup` **deletes and recreates the entire PostgreSQL cluster**.
Stop writers and pause automated deployments. For a planned restore to the
latest state, verify that the last writes have reached the WAL archive.

1. Identify the source in the backup bucket: `postgres-001/base/`
   means `RESTORE_FROM_SERVER_NAME=postgres-001`. Check the backup completion
   time; a newer generation alone does not prove that it contains a usable
   backup.
2. Set `POSTGRES_BACKUP_SERVER_NAME` in the deployment's `repo.config` to a new,
   empty server name, e.g. `postgres-002`. Keep this change for subsequent
   deploys. Do not apply it to the old cluster before restoring.
3. Run **one** of the following commands:

```bash
# latest state
make --directory charts/postgres restore-backup RESTORE_FROM_SERVER_NAME=postgres-001
# point in time
make --directory charts/postgres restore-backup RESTORE_FROM_SERVER_NAME=postgres-001 \
  RESTORE_TIME=2026-12-25T10:30:36Z
```

Before confirmation the command checks that the server names differ and renders
the release. It does not inspect S3. Verify that the source contains a
completed base backup and the required WALs, and that the destination is
empty. Otherwise recovery can fail after the cluster has been deleted.

After the restore, verify the data and the new base backup before resuming
writers and normal deployments. The first Helmfile diff removes recovery
settings. The running database is not initialized again. Never roll the
active server name back to the source archive.

Which backup is restored:

| `RESTORE_TIME` | base backup | recovered state |
| --- | --- | --- |
| unset | latest | latest archived WAL |
| a time | latest completed before it | that time |

Gotchas:
- use a timestamp with timezone; PITR needs WAL covering a transaction after it
- the base backup at the end is needed: the new server name holds no base
  backup until then, and the `ScheduledBackup` only backs up immediately when
  it is created, not when the cluster is
- for an earlier generation, select the server name that covers the requested time
- deleting the cluster deletes its generated secrets (`postgres-app`,
  `postgres-superuser`); the restore recreates them with new passwords, so
  clients must read the new `postgres-app`
- the PostgreSQL major version must match the backup
- the 30-day retention applies to the active server name; manage older
  generations separately
- restoring from a `Backup` resource (`recovery.method: backup`) does not work
  with backups taken by the plugin

Sources:
- https://cloudnative-pg.io/plugin-barman-cloud/docs/usage/#restoring-a-cluster
- https://cloudnative-pg.io/docs/1.31/recovery#recovery-from-an-object-store-with-the-barman-cloud-plugin
- https://cloudnative-pg.io/docs/1.31/recovery#point-in-time-recovery-pitr
- https://cloudnative-pg.io/docs/1.31/recovery#recovery-targets
- https://cloudnative-pg.io/docs/1.31/backup#scheduled-backups
