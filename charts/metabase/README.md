# Metabase

Runs as the `metabase` Helmfile release at `https://<K8S_MONITORING_FQDN>/metabase`,
behind the shared basic-auth and IP-whitelist middlewares of the Traefik release.

## Before the first start

Metabase needs its application database and a read-only user for the simcore
database. Generate the SQL from the deployment configuration and run it in psql:

```bash
set -a; source "$REPO_CONFIG_LOCATION"; set +a
envsubst < configure_metabase.sql.template > configure_metabase.sql
```

## Removing it again

1. `make --directory ./charts helmfile-destroy RELEASE=metabase`
2. Clean the database with `remove_metabase.sql.template`, generated the same way.

## Manual settings

Metabase has no provisioning for these, they are set in its admin settings:

- Email: `FROM NAME` names the deployment, `REPLY-TO ADDRESS` is not the support address.
- Localization: first day of the week is Monday.
