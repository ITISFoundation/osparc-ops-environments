REPO_BASE_DIR := $(shell git rev-parse --show-toplevel)

include ${REPO_BASE_DIR}/scripts/common.Makefile

#
# Variables
#

POSTGRES_NAMESPACE ?= postgres
POSTGRES_CLUSTER_NAME ?= postgres

BACKUP_TIMEOUT_SECONDS ?= 7200

RESTORE_TIMEOUT_SECONDS ?= 7200

FORCE_CONFIRM ?= false

#
# Public / Exposed targets
#

.PHONY: create-manual-backup
create-manual-backup: guard-valid-POSTGRES_CLUSTER_NAME \
					  manual-operations/manual_backup.yaml \
					  guard-optional-bool-FORCE_CONFIRM
create-manual-backup: ## Create a backup
	@kubecontext=$$(kubectl config current-context); \
	$(call confirm_action,Create a postgres backup ('$$kubecontext' cluster)?,yes,$(FORCE_CONFIRM))
	@backup=$$(kubectl create -f manual-operations/manual_backup.yaml -o name) && \
	$(MAKE) --no-print-directory wait-for-backup BACKUP_NAME=$$backup && \
	kubectl get $$backup --namespace $(POSTGRES_NAMESPACE) -o yaml

# Picks from the requested source archive only:
# - RESTORE_TIME empty: the latest base backup, replayed to the last archived WAL
# - RESTORE_TIME set: the latest base backup completed before it, replayed up to RESTORE_TIME
.PHONY: restore-backup
restore-backup: manual-operations/values.restore.yaml
restore-backup: ## Restore from backup (latest, or at RESTORE_TIME)
	@$(call helmfile_postgres_restore,template) >/dev/null
	@$(call confirm_restore)
	@$(call delete_postgres_cluster)
	@$(call helmfile_postgres_restore,sync)
	@$(MAKE) --no-print-directory wait-for-cluster
	@$(MAKE) --no-print-directory create-manual-backup \
		FORCE_CONFIRM=true \
		BACKUP_PURPOSE="after restoring $(RESTORE_FROM_SERVER_NAME)"

#
# Artifacts
#

.PHONY: manual-operations/manual_backup.yaml
manual-operations/manual_backup.yaml: manual-operations/manual_backup.yaml.template \
		guard-BACKUP_PURPOSE
	@POSTGRES_NAMESPACE=$(POSTGRES_NAMESPACE) \
	POSTGRES_CLUSTER_NAME=$(POSTGRES_CLUSTER_NAME) \
	envsubst < $< > $@

.PHONY: manual-operations/values.restore.yaml
manual-operations/values.restore.yaml: manual-operations/values.restore.yaml.template \
		guard-valid-RESTORE_FROM_SERVER_NAME
	@RESTORE_FROM_SERVER_NAME="$(RESTORE_FROM_SERVER_NAME)" \
	RESTORE_TIME="$${RESTORE_TIME:-}" envsubst < $< > $@

#
# Helpers
#

define helmfile_postgres_restore
$(MAKE_C) $(REPO_BASE_DIR)/charts helmfile-$(1) \
	RELEASE=postgres \
	HELMFILE_COMMAND_ARGS="--values $(CURDIR)/manual-operations/values.restore.yaml"
endef

define confirm_restore
context=$$(kubectl config current-context) || exit 1; \
echo "Check S3: completed backup under $$RESTORE_FROM_SERVER_NAME, empty destination."; \
$(call confirm_action,Delete postgres in '$$context' and restore the selected backup?)
endef

define delete_postgres_cluster
kubectl delete clusters.postgresql.cnpg.io $(POSTGRES_CLUSTER_NAME) \
	--namespace $(POSTGRES_NAMESPACE) \
	--ignore-not-found \
	--wait
endef

.PHONY: wait-for-backup
wait-for-backup: guard-BACKUP_NAME
	@kubectl get $(BACKUP_NAME) --namespace $(POSTGRES_NAMESPACE)
	@set -e; \
	while (( SECONDS < $(BACKUP_TIMEOUT_SECONDS) )); do \
		sleep 15s; \
		kubectl get $(BACKUP_NAME) --namespace $(POSTGRES_NAMESPACE) --no-headers; \
		phase=$$(kubectl get $(BACKUP_NAME) \
			--namespace $(POSTGRES_NAMESPACE) \
			-o jsonpath='{.status.phase}'); \
		case $$phase in completed) exit 0 ;; failed) exit 1 ;; esac; \
	done; \
	echo 'Backup timed out.'; exit 1

.PHONY: guard-valid-RESTORE_FROM_SERVER_NAME
guard-valid-RESTORE_FROM_SERVER_NAME:
	@if [ -z "$$RESTORE_FROM_SERVER_NAME" ]; then \
		echo 'RESTORE_FROM_SERVER_NAME is missing. Use the previous POSTGRES_BACKUP_SERVER_NAME.'; \
		echo 'TIP: check the backup bucket for <server_name>/base/.'; \
		exit 1; \
	fi
	@source "$(REPO_CONFIG_LOCATION)" || exit 1; \
	if [ "$$RESTORE_FROM_SERVER_NAME" = "$${POSTGRES_BACKUP_SERVER_NAME:?}" ]; then \
		echo "RESTORE_FROM_SERVER_NAME and POSTGRES_BACKUP_SERVER_NAME are both '$$RESTORE_FROM_SERVER_NAME'."; \
		echo "TIP: set POSTGRES_BACKUP_SERVER_NAME in repo.config" \
			"to a new server name, e.g. postgres-001 --> postgres-002."; \
		echo 'See https://cloudnative-pg.io/docs/1.31/recovery#restoring-into-a-cluster-with-a-backup-section'; \
		exit 1; \
	fi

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

# Ready: recovery finished and the primary accepts connections; stays false
# while the destination archive is occupied ('Setting up primary').
# ContinuousArchiving: WAL reaches the new server name, so the follow-up
# backup does not hang in 'started'/'pending'.
# https://cloudnative-pg.io/docs/1.31/troubleshooting#conditions
.PHONY: wait-for-cluster
wait-for-cluster: guard-valid-POSTGRES_CLUSTER_NAME
	# wait for postgres cluster to be ready and archiving WAL
	@kubectl wait clusters.postgresql.cnpg.io/$(POSTGRES_CLUSTER_NAME) \
		--namespace $(POSTGRES_NAMESPACE) \
		--for=condition=Ready \
		--timeout=$(RESTORE_TIMEOUT_SECONDS)s
	@kubectl wait clusters.postgresql.cnpg.io/$(POSTGRES_CLUSTER_NAME) \
		--namespace $(POSTGRES_NAMESPACE) \
		--for=condition=ContinuousArchiving \
		--timeout=$(RESTORE_TIMEOUT_SECONDS)s
