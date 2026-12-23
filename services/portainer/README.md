# portainer stack

Stack to deploy portainer service and all agents (one per node)

- [https://portainer.readthedocs.io/en/stable/](https://portainer.readthedocs.io/en/stable/)

After rotating Docker Hub credentials in `repo.config`, run
`make rotate-portainer-registry-credentials` in `services/portainer` to refresh
Portainer without redeploying the stack.

### Portainer service

![GitHub last commit](https://img.shields.io/github/last-commit/portainer/portainer?label=github%20last%20commit) [![Docker Pulls](https://img.shields.io/docker/pulls/portainer/portainer.svg)](https://hub.docker.com/r/portainer/portainer/tags)

### Agent service

![GitHub last commit](https://img.shields.io/github/last-commit/portainer/agent?label=github%20last%20commit)
[![Docker Pulls](https://img.shields.io/docker/pulls/portainer/agent.svg)](https://hub.docker.com/r/portainer/agent/tags)
