# Welcome to our Kubernetes deployment

## Installing requirements

They are installed automatically on cluster start

## Running k8s cluster locally

Use `./local-k8s.Makefile` targets.

## FAQ

#### helmfile apply fails. Files cannot be rendered properly. How to debug?

Use `helmfile-tempalate` target with `--debug` argument. Example:

```bash
make helmfile-template RELEASE=traefik HELMFILE_EXTRA_ARGS='--debug'
```

This will print generated files even if format is not valid. Having this text can help you identify what is wrong.
