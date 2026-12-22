---
name: add-helm-chart
description: Add a new Kubernetes application (Helm chart / helmfile release) under charts/. Use when asked to add, deploy, or introduce a new workload, service, or helm chart to the Kubernetes deployment.
---

# Add a Kubernetes Helm chart

Every app lives in `charts/<release-name>/` and is deployed as a release in
[charts/helmfile.yaml.gotmpl](../../../charts/helmfile.yaml.gotmpl).
The requirements in [charts/AGENTS.md](../../../charts/AGENTS.md) are mandatory.

Copy structure and patterns from an existing chart of the same flavour.
Don't write them from scratch.

## 1. Pick the chart flavour

| Situation | Flavour | Reference |
|---|---|---|
| Upstream helm chart exists | Local wrapper chart with the upstream chart as dependency | `charts/headlamp/` |
| Only a container image exists | `oci://ghcr.io/bjw-s-labs/helm/app-template` + values file only | `charts/adminer/` |
| Only our own manifests | Local chart with `templates/` only | `charts/security-hardening/` |

The directory name **must equal the release name**. Otherwise CI
(`charts/.deployments/ci/Makefile` → `check-trivy-coverage`) fails.

## 2. Create the chart

- `namespace.yaml`: own namespace per release, like the reference chart.
- Wrapper chart: run `helm dependency update charts/<release-name>` and commit `Chart.lock`.
- Use `requiredEnv "VAR"` for deployment-specific config. Use `.Values.sharedOps.*`
  (`charts/helmfile_environment.shared_ops.yaml`) for values shared between charts,
  such as traefik middleware refs.
- Put variant-specific overrides into extra values files, selected via
  `<release>.extra_values_files` (see `charts/grafana/`).
- Select NetworkPolicy pods by labels the chart derives deterministically from the
  release rather than by incidental upstream template labels: app-template yields
  `app.kubernetes.io/name`/`instance`; a wrapper chart pins its own `app.simcore.io/*`
  pod labels (see `charts/headlamp/`).

## 3. Register the release

Add it to `charts/helmfile.yaml.gotmpl`, copying the reference release
(namespace presync/postuninstall hooks, `createNamespace: false`, `values`).

- Add `needs:` for every dependency (traefik if exposed, CRD providers, cert-manager, …).
- Add the upstream repo to `repositories:` if helmfile uses it directly.
- Wrap releases that are optional per deployment in an `<release>.enabled` check
  (see `s3manager`).

## 4. CI and tooling

- New `requiredEnv` variables: add stub values to the `repo.config` of **every**
  deployment that renders the release — `.deployments/ci` (lint/template/trivy) and
  `.deployments/local` (the deploy job installs all releases on a kind cluster). A stub
  missing from one of them fails that job with `required env var ... is not set`. The
  stubbed host need not resolve as long as no probe connects to it (see
  `POSTGRES_ENDPOINT`).
- Optional release: enable it in `charts/.deployments/ci/helmfile_environment.yaml`.
- app-template chart: add the values file to the `customManagers` pattern in `renovate.jsonc`.
- Unavoidable trivy findings: add a scoped, justified entry to `charts/.trivyignore.yaml`.

## 5. Validate

The repo-root `.config.location` points to the active `repo.config`. Back it up,
point it to `charts/.deployments/ci/repo.config`, and restore it afterwards.
Then run in `charts/`:

- `make helmfile-lint RELEASE=<release-name>`
- `make helmfile-template RELEASE=<release-name>`
- `make trivy-scan TRIVY_TEMPLATES_DIR=/tmp/rendered-helm-templates`
- `make --directory .deployments/ci check-trivy-coverage TRIVY_TEMPLATES_DIR=/tmp/rendered-helm-templates`

On a cluster, run `make helmfile-diff RELEASE=<release-name>` before applying.
