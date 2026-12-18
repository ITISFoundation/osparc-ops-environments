REPO_BASE_DIR := $(shell git rev-parse --show-toplevel)

include ${REPO_BASE_DIR}/scripts/common.Makefile
include $(REPO_CONFIG_LOCATION)

#
# Vars
#

K8S_CLUSTER_NAME := osparc-cluster

#
# Targets
#

.PHONY: install-k8s-tools
install-k8s-tools: ## Installs k8s tools for local environments (mirror of the cluster versions, see mise.local.toml)
	@mise trust --quiet mise.local.toml && mise install

create-k8s-cluster: install-k8s-tools ## Creates a local Kubernetes cluster
	@mise exec -- $(REPO_BASE_DIR)/scripts/create_local_k8s_cluster.bash $(K8S_CLUSTER_NAME)
	@echo "";
	@echo "Cluster has been deployed locally. See: https://$(K8S_MONITORING_FQDN)/headlamp/ for overview";
	@echo "    For secure connections self-signed certificates are used.";
	@echo "";

delete-k8s-cluster: install-k8s-tools ## Deletes the local Kubernetes cluster
	@mise exec -- kind delete cluster --name $(K8S_CLUSTER_NAME)
	@echo "Local Kubernetes cluster $(K8S_CLUSTER_NAME) has been deleted."
