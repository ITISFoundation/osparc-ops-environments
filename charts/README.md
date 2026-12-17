# Welcome to our Kubernetes deployment

## Installing requirements

Dependencies are pinned in [`mise.toml`](mise.toml). Install [mise](https://mise.jdx.dev/installing-mise.html), then from this directory:

```bash
make install-tools
```

Within `charts/`, mise puts these tools on the `PATH` automatically, so the `make` targets here work directly.

## Running k8s cluster locally

Use `./local-k8s.Makefile` targets.

## FAQ

#### helmfile apply fails. Files cannot be rendered properly. How to debug?

Use `helmfile-tempalate` target with `--debug` argument. Example:

```bash
make helmfile-template RELEASE=traefik HELMFILE_EXTRA_ARGS='--debug'
```

This will print generated files even if format is not valid. Having this text can help you identify what is wrong.
