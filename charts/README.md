# Welcome to our Kubernetes deployment

## Installing requirements

The local dev toolchain mirrors the versions on the real clusters and is pinned in
[`mise.local.toml`](mise.local.toml) — it is kept in sync **manually** after a cluster
upgrade (renovate does not bump it). Install [mise](https://mise.jdx.dev/installing-mise.html), then from this directory:

```bash
make -f local-k8s.Makefile install-k8s-tools
```

Within `charts/`, mise puts these tools on the `PATH` automatically, so the `make`
targets here and direct `helmfile`/`trivy`/`kind`/`kubectl` use work without further setup.

## Running k8s cluster locally

Use `./local-k8s.Makefile` targets.

## FAQ

#### helmfile apply fails. Files cannot be rendered properly. How to debug?

Use `helmfile-tempalate` target with `--debug` argument. Example:

```bash
make helmfile-template RELEASE=traefik HELMFILE_EXTRA_ARGS='--debug'
```

This will print generated files even if format is not valid. Having this text can help you identify what is wrong.
