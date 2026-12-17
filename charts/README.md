# Welcome to our Kubernetes deployment

## Installing requirements

The dev toolchain mirrors the versions on the real clusters and is pinned in
[`mise.dev.toml`](mise.dev.toml) — it is kept in sync **manually** after a cluster
upgrade (renovate does not bump it). Install [mise](https://mise.jdx.dev/installing-mise.html), then from this directory:

```bash
make install-dev-tools
```

To use the tools directly (`helmfile`, `trivy`, `kind`, `kubectl` in your shell), mise must load the
dev environment: export `MISE_ENV=dev` within this repo (e.g. via [direnv](https://direnv.net/)),
and mise puts them on the `PATH` automatically within `charts/`.

## Running k8s cluster locally

Use `./local-k8s.Makefile` targets.

## FAQ

#### helmfile apply fails. Files cannot be rendered properly. How to debug?

Use `helmfile-tempalate` target with `--debug` argument. Example:

```bash
make helmfile-template RELEASE=traefik HELMFILE_EXTRA_ARGS='--debug'
```

This will print generated files even if format is not valid. Having this text can help you identify what is wrong.
