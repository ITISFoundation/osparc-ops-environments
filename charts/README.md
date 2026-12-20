# Welcome to our Kubernetes deployment

## Preqrequisites

Install mise. See https://mise.jdx.dev/installing-mise.html

## Quickstart

1) Configure `.config.location` to point to `charts/.deployments/local/repo.config` (use absolute path)
2) Create a cluster with `./charts/local-k8s.Makefile` targets
3) Deploy services with `helmfile-sync` target from `./charts/Makefile`
