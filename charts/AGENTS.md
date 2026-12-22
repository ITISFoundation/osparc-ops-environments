# Charts instructions

## Workloads

- Every workload pins its placement with a node selector until it is
  deliberately designed to run globally (e.g. a DaemonSet covering the whole cluster).

- Every workload must respect [SECURITY.md](./SECURITY.md)

- Every critical workload (e.g. Database) must be highly available, restartable without downtine, have alerts and grafana dashboards

- Every workload must have probes (e.g. startup, liveness, readiness)

- Every OPS workload exposed (e.g. metrics or logs UI) must have secure connection (TLS), password authentication, ip whitelist

- Every workload version (remote chart or image if local chart) is tracked by Renovate
