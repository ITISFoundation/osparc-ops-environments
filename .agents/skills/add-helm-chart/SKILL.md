---
name: add-helm-chart
description: Adds Kubernetes workloads as Helmfile releases under charts/. Use when adding a Helm chart, deploying a container image as a new workload, or migrating a service to Kubernetes.
---

# Add a Kubernetes Helm chart

## Workflow

1. **Choose a reference** based on what is available:
   - Upstream Helm chart: [headlamp](../../../charts/headlamp/) (wrapper).
   - Container image only: [adminer](../../../charts/adminer/) (`app-template`).
   - Repository-owned manifests: [security-hardening](../../../charts/security-hardening/).

2. **Add the release.** Read [charts/AGENTS.md](../../../charts/AGENTS.md), then
   adapt the reference layout and its entry in [Helmfile](../../../charts/helmfile.yaml.gotmpl).
   Keep the files in `charts/<release-name>/`. A wrapper chart's dependency
   needs its repository under `repositories:`, or `helm dependency build` fails.
   Update repo.config with new env variables in all deployments (./charts/.deployments).
   Every NetworkPolicy port references its source of truth. A port other
   workloads connect to comes from a repo.config env variable, so they reuse
   it; when the upstream image fixes the number, `fail` rendering if the value
   differs. Any other port references the chart value that configures it, or
   the container's port name.

3. **Validate.** Use the deployment configuration and check commands from
   [Code static analysis](../../../.github/workflows/code_static_analysis.yml) and
   [Deploy charts on local k8s cluster](../../../.github/workflows/deploy_k8s_cluster.yml).
   Fix failures and rerun the affected checks until they pass. Report checks
   that could not be run.
