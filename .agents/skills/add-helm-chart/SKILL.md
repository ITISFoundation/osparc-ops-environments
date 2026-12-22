---
name: add-helm-chart
description: Add a new Kubernetes workload (helm chart/helmfile release).
---

# Add a Kubernetes Helm chart

Follow the closest example for the chart layout and its entry in
`charts/helmfile.yaml.gotmpl`. Match the new directory name to the release name.

- Upstream Helm chart: [headlamp](../../../charts/headlamp/) (wrapper).
- Container image: [adminer](../../../charts/adminer/) (`app-template`).
- Repository-owned manifests: [security-hardening](../../../charts/security-hardening/).

## Validate

Use the workflow definitions for the deployment configuration and check commands:

- [Code static analysis](../../../.github/workflows/code_static_analysis.yml)
- [Deploy charts on local k8s cluster](../../../.github/workflows/deploy_k8s_cluster.yml)

## Iterate

Iterate on validation errors until they are fixed.
