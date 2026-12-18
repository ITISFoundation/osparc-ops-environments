# Deployment configurations

Every directory here is one deployment configuration:

- `repo.config` - the variables the charts read through `requiredEnv`, sourced by bash
- `helmfile_environment.yaml` - which charts are enabled and which extra values files apply

`.config.location` in the repository root selects the deployment: it holds the absolute
path of a `repo.config`. Whichever one it names, the targets below `charts/` work the same:

```bash
make --directory ./charts helmfile-diff
make --directory ./charts helmfile-apply
```

## ci

A real deployment directory structure with stub values, used for static code analysis
only. It enables all charts, including contradictory ones (topolvm and aws-ebs-csi-driver
both create a default storage class), so it cannot run workloads.

## local

The kind cluster of `local-k8s.Makefile`, with dev-only placeholder values. It is
committed so testing a chart change needs no access to the osparc-config repository:

```bash
echo $(realpath charts/.deployments/local/repo.config) > .config.location
make --directory ./charts -f local-k8s.Makefile create-k8s-cluster
kubectl config use-context kind-osparc-cluster # helmfile uses the current context
make --directory ./charts helmfile-diff
```

`KUBERNETES_WEBINTERNAL_PORT_NUMBER` has to stay one of the `extraPortMappings` of
`scripts/kind_config.yaml`.
