REPO_BASE_DIR := $(shell git rev-parse --show-toplevel)

include ${REPO_BASE_DIR}/scripts/common.Makefile

#
# Variables
#

POSTGRES_NAMESPACE ?= postgres
POSTGRES_CLUSTER_NAME ?= postgres
BARMAN_PLUGIN := barman-cloud.cloudnative-pg.io

BACKUP_TIMEOUT_SECONDS ?= 7200

# top-level prefix in the backup bucket the restore reads from
RESTORE_FROM_SERVER_NAME ?=
RESTORE_TIMEOUT_SECONDS ?= 7200
RESTORE_TIME ?=

FORCE_CONFIRM ?= false

#
# Public / Exposed targets
#

.PHONY: create-backup
create-backup: guard-valid-POSTGRES_CLUSTER_NAME \
			   manual-operations/on_demand_backup.yaml \
			   guard-optional-bool-FORCE_CONFIRM
create-backup: ## Create backup
	@kubecontext=$$(kubectl config current-context); \
	$(call confirm_action,Create a postgres backup ('$$kubecontext' cluster)?,yes,$(FORCE_CONFIRM))
	# Creating postgres backup
	@backup=$$(kubectl create -f manual-operations/on_demand_backup.yaml -o name) && \
	kubectl wait $$backup \
		--namespace $(POSTGRES_NAMESPACE) \
		--for=jsonpath='{.status.phase}'=completed \
		--timeout=$(BACKUP_TIMEOUT_SECONDS)s && \
	kubectl get $$backup --namespace $(POSTGRES_NAMESPACE) -o yaml

.PHONY: restore
restore: guard-valid-POSTGRES_NAMESPACE \
		 guard-optional-RESTORE_TIME \
		 guard-valid-RESTORE_FROM_SERVER_NAME
restore: ## Restore from backup (latest, or at RESTORE_TIME)
	@server_name=$(call get_restore_from_server_name); \
	kubecontext=$$(kubectl config current-context); \
	$(call confirm_action,Restore postgres ('$$kubecontext' cluster) from '$$server_name'?); \
	$(MAKE) --no-print-directory restore-from-server-name \
		RESTORE_FROM_SERVER_NAME=$$server_name \
		RESTORE_TO_SERVER_NAME=$(POSTGRES_CLUSTER_NAME)-$$(date -u +%Y%m%d%H%M%S)

#
# Artifacts
#

.PHONY: manual-operations/on_demand_backup.yaml
manual-operations/on_demand_backup.yaml: manual-operations/on_demand_backup.yaml.template
	@POSTGRES_NAMESPACE=$(POSTGRES_NAMESPACE) \
	POSTGRES_CLUSTER_NAME=$(POSTGRES_CLUSTER_NAME) \
	envsubst < $< > $@

.PHONY: manual-operations/values.restore.yaml
manual-operations/values.restore.yaml: manual-operations/values.restore.yaml.template
	@POSTGRES_CLUSTER_NAME=$(POSTGRES_CLUSTER_NAME) \
	RESTORE_FROM_SERVER_NAME=$(RESTORE_FROM_SERVER_NAME) \
	RESTORE_TO_SERVER_NAME=$(RESTORE_TO_SERVER_NAME) \
	RESTORE_TIME=$(RESTORE_TIME) \
	envsubst < $< > $@

#
# Helpers
#

.PHONY: guard-valid-POSTGRES_NAMESPACE
guard-valid-POSTGRES_NAMESPACE: guard-POSTGRES_NAMESPACE
	@kubectl get namespace $(POSTGRES_NAMESPACE) >/dev/null 2>&1 || { \
		kubecontext=$$(kubectl config current-context); \
		echo "Namespace '$(POSTGRES_NAMESPACE)' not found in kubectl context '$$kubecontext'."; \
		echo "TIP: list postgres clusters with their namespaces:"; \
		echo "  kubectl get clusters.postgresql.cnpg.io --all-namespaces"; \
		exit 1; \
	}

.PHONY: guard-valid-POSTGRES_CLUSTER_NAME
guard-valid-POSTGRES_CLUSTER_NAME: guard-POSTGRES_CLUSTER_NAME guard-valid-POSTGRES_NAMESPACE
	@kubectl get clusters.postgresql.cnpg.io $(POSTGRES_CLUSTER_NAME) \
		--namespace $(POSTGRES_NAMESPACE) >/dev/null 2>&1 || { \
		echo "Postgres cluster '$(POSTGRES_CLUSTER_NAME)' not found" \
			"in namespace '$(POSTGRES_NAMESPACE)'."; \
		echo "TIP: list postgres clusters in the namespace:"; \
		echo "  kubectl get clusters.postgresql.cnpg.io --namespace $(POSTGRES_NAMESPACE)"; \
		exit 1; \
	}

define get_current_server_name
kubectl get clusters.postgresql.cnpg.io $(POSTGRES_CLUSTER_NAME) \
	--namespace $(POSTGRES_NAMESPACE) \
	--ignore-not-found \
	-o jsonpath='{.spec.plugins[?(@.name=="$(BARMAN_PLUGIN)")].parameters.serverName}'
endef

define get_restore_from_server_name
$${RESTORE_FROM_SERVER_NAME:-$$($(call get_current_server_name))}
endef

.PHONY: guard-valid-RESTORE_FROM_SERVER_NAME
guard-valid-RESTORE_FROM_SERVER_NAME: guard-valid-POSTGRES_NAMESPACE
	@server_name=$(call get_restore_from_server_name); \
	[ -n "$$server_name" ] || { \
		echo "Argument 'RESTORE_FROM_SERVER_NAME' is missing and postgres cluster" \
			"'$(POSTGRES_CLUSTER_NAME)' not found in namespace '$(POSTGRES_NAMESPACE)'."; \
		echo "It names the backup archive to restore from: a top-level prefix" \
			"in the backup bucket (POSTGRES_BACKUP_S3_BUCKET_NAME in repo.config)."; \
		echo "TIP: list the prefixes in s3manager (https://<K8S_MONITORING_FQDN>/s3manager):"; \
		echo "  the newest '$(POSTGRES_CLUSTER_NAME)-<UTC timestamp>' is the latest archive,"; \
		echo "  '$(POSTGRES_CLUSTER_NAME)' if the cluster was never restored."; \
		echo "TIP: make restore RESTORE_FROM_SERVER_NAME=<prefix>"; \
		exit 1; \
	}

.PHONY: wait-for-cluster
wait-for-cluster: guard-valid-POSTGRES_CLUSTER_NAME
	@kubectl wait clusters.postgresql.cnpg.io/$(POSTGRES_CLUSTER_NAME) \
		--namespace $(POSTGRES_NAMESPACE) \
		--for=condition=Ready \
		--timeout=$(RESTORE_TIMEOUT_SECONDS)s
	@kubectl wait clusters.postgresql.cnpg.io/$(POSTGRES_CLUSTER_NAME) \
		--namespace $(POSTGRES_NAMESPACE) \
		--for=condition=ContinuousArchiving \
		--timeout=$(RESTORE_TIMEOUT_SECONDS)s

.PHONY: restore-from-server-name
restore-from-server-name: guard-RESTORE_FROM_SERVER_NAME \
					 guard-RESTORE_TO_SERVER_NAME \
					 manual-operations/values.restore.yaml
	@$(MAKE_C) $(REPO_BASE_DIR)/charts helmfile-template \
		RELEASE=postgres \
		HELMFILE_COMMAND_ARGS="--values $(CURDIR)/manual-operations/values.restore.yaml" >/dev/null
	@kubectl delete clusters.postgresql.cnpg.io $(POSTGRES_CLUSTER_NAME) \
		--namespace $(POSTGRES_NAMESPACE) \
		--ignore-not-found \
		--wait
	@$(MAKE_C) $(REPO_BASE_DIR)/charts helmfile-sync \
		RELEASE=postgres \
		HELMFILE_COMMAND_ARGS="--values $(CURDIR)/manual-operations/values.restore.yaml"
	@$(MAKE) --no-print-directory wait-for-cluster
	@$(MAKE) --no-print-directory create-backup FORCE_CONFIRM=true
