REPO_BASE_DIR := $(shell git rev-parse --show-toplevel)

include ${REPO_BASE_DIR}/scripts/common.Makefile

#
# Variables
#

POSTGRES_NAMESPACE ?= postgres
POSTGRES_CLUSTER_NAME ?= postgres
BACKUP_TIMEOUT_SECONDS ?= 7200
FORCE_CONFIRM ?= false

#
# Helpers
#

.PHONY: guard-valid-POSTGRES_NAMESPACE
guard-valid-POSTGRES_NAMESPACE: guard-POSTGRES_NAMESPACE
	@kubectl get namespace $(POSTGRES_NAMESPACE) >/dev/null 2>&1 || { \
		echo "Namespace '$(POSTGRES_NAMESPACE)' not found in kubectl context '$$(kubectl config current-context)'."; \
		echo "TIP: list postgres clusters with their namespaces: kubectl get clusters.postgresql.cnpg.io --all-namespaces"; \
		exit 1; \
	}

.PHONY: guard-valid-POSTGRES_CLUSTER_NAME
guard-valid-POSTGRES_CLUSTER_NAME: guard-POSTGRES_CLUSTER_NAME guard-valid-POSTGRES_NAMESPACE
	@kubectl get clusters.postgresql.cnpg.io $(POSTGRES_CLUSTER_NAME) --namespace $(POSTGRES_NAMESPACE) >/dev/null 2>&1 || { \
		echo "Postgres cluster '$(POSTGRES_CLUSTER_NAME)' not found in namespace '$(POSTGRES_NAMESPACE)'."; \
		echo "TIP: list postgres clusters in the namespace: kubectl get clusters.postgresql.cnpg.io --namespace $(POSTGRES_NAMESPACE)"; \
		exit 1; \
	}

.PHONY: guard-valid-BACKUP_NAME
guard-valid-BACKUP_NAME: guard-BACKUP_NAME guard-valid-POSTGRES_NAMESPACE
	@kubectl get backups.postgresql.cnpg.io $(BACKUP_NAME) --namespace $(POSTGRES_NAMESPACE) >/dev/null 2>&1 || { \
		echo "Backup '$(BACKUP_NAME)' not found in namespace '$(POSTGRES_NAMESPACE)'."; \
		echo "TIP: list backups in the namespace: kubectl get backups.postgresql.cnpg.io --namespace $(POSTGRES_NAMESPACE)"; \
		exit 1; \
	}

.PHONY: wait-for-backup
wait-for-backup: guard-valid-BACKUP_NAME
	@backup=backups.postgresql.cnpg.io/$(BACKUP_NAME); \
	kubectl get $$backup --namespace $(POSTGRES_NAMESPACE) && \
	while sleep 15s; do \
		kubectl get $$backup --namespace $(POSTGRES_NAMESPACE) --no-headers; \
		phase=$$(kubectl get $$backup --namespace $(POSTGRES_NAMESPACE) -o jsonpath='{.status.phase}'); \
		case $$phase in completed) exit 0 ;; failed) exit 1 ;; esac; \
		[ $$SECONDS -lt $(BACKUP_TIMEOUT_SECONDS) ] || { echo "Backup timed out after $(BACKUP_TIMEOUT_SECONDS)s"; exit 1; }; \
	done

#
# Artifacts
#

.PHONY: on_demand_backup.yaml
on_demand_backup.yaml: on_demand_backup.yaml.template
	@POSTGRES_NAMESPACE=$(POSTGRES_NAMESPACE) POSTGRES_CLUSTER_NAME=$(POSTGRES_CLUSTER_NAME) \
	envsubst < $< > $@

#
# Public / Exposed targets
#

.PHONY: create-backup
create-backup: guard-valid-POSTGRES_CLUSTER_NAME \
			   on_demand_backup.yaml \
			   guard-optional-bool-FORCE_CONFIRM
create-backup: ## Create backup
	@kubecontext=$$(kubectl config current-context); \
	$(call confirm_action,Create a postgres backup ('$$kubecontext' cluster)?,yes,$(FORCE_CONFIRM))
	@backup=$$(kubectl create -f on_demand_backup.yaml -o jsonpath='{.metadata.name}') && \
	$(MAKE) --no-print-directory wait-for-backup BACKUP_NAME=$$backup && \
	kubectl get backups.postgresql.cnpg.io/$$backup --namespace $(POSTGRES_NAMESPACE) -o yaml
