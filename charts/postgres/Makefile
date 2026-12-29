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
create-manual-backup: ## Create a backup, BACKUP_PURPOSE says why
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
	@$(call helmfile_restore,template) >/dev/null
	@$(call confirm_restore)
	@$(call delete_postgres_cluster)
	@$(call helmfile_restore,sync)
	@$(MAKE) --no-print-directory wait-for-cluster
	@$(MAKE) --no-print-directory create-manual-backup \
		FORCE_CONFIRM=true \
		BACKUP_PURPOSE="after restoring $(RESTORE_FROM_PREFIX)"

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
		guard-valid-RESTORE_FROM_PREFIX
	@source "$(REPO_CONFIG_LOCATION)" && \
	POSTGRES_BACKUP_S3_BUCKET_NAME="$${POSTGRES_BACKUP_S3_BUCKET_NAME:?}" \
	RESTORE_TIME="$${RESTORE_TIME:-}" envsubst < $< > $@

#
# Helpers
#

define helmfile_restore
$(MAKE_C) $(REPO_BASE_DIR)/charts helmfile-$(1) \
	RELEASE=postgres \
	HELMFILE_COMMAND_ARGS="--values $(CURDIR)/$<"
endef

define confirm_restore
context=$$(kubectl config current-context) || exit 1; \
echo "Verify a completed backup in $$RESTORE_FROM_PREFIX and an empty destination in S3."; \
$(call confirm_action,Delete postgres in '$$context' and restore the selected backup?)
endef

define delete_postgres_cluster
kubectl delete clusters.postgresql.cnpg.io postgres \
	--namespace postgres \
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

.PHONY: guard-valid-RESTORE_FROM_PREFIX
guard-valid-RESTORE_FROM_PREFIX:
	@test "$(POSTGRES_CLUSTER_NAME)/$(POSTGRES_NAMESPACE)" = postgres/postgres || { \
		echo 'Restore only supports the postgres release in namespace postgres.'; \
		exit 1; \
	}
	@test -n "$$RESTORE_FROM_PREFIX" || { \
		echo 'RESTORE_FROM_PREFIX is missing. Use the previous POSTGRES_BACKUP_S3_PREFIX.'; \
		echo 'TIP: check the backup bucket for <prefix>/postgres/base/.'; \
		exit 1; \
	}
	@[[ $$RESTORE_FROM_PREFIX =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$$ ]] || { \
		echo 'RESTORE_FROM_PREFIX must be a single path component.'; \
		exit 1; \
	}
	@source "$(REPO_CONFIG_LOCATION)" || exit 1; \
	test "$$RESTORE_FROM_PREFIX" != "$${POSTGRES_BACKUP_S3_PREFIX:?}" || { \
		echo 'Source and destination match. Change POSTGRES_BACKUP_S3_PREFIX in repo.config.'; \
		exit 1; \
	}
	@timestamp='^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}([.][0-9]+)?'; \
	zone='(Z|[+-][0-9]{2}:[0-9]{2})$$'; \
	[[ -z $$RESTORE_TIME || $$RESTORE_TIME =~ $$timestamp$$zone ]] || { \
		echo 'RESTORE_TIME must include a timezone, e.g. 2026-12-25T10:30:36Z.'; \
		exit 1; \
	}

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

.PHONY: wait-for-cluster
wait-for-cluster: guard-valid-POSTGRES_CLUSTER_NAME
	# wait for postgres cluster to be ready
	@kubectl wait clusters.postgresql.cnpg.io/$(POSTGRES_CLUSTER_NAME) \
		--namespace $(POSTGRES_NAMESPACE) \
		--for=condition=Ready \
		--timeout=$(RESTORE_TIMEOUT_SECONDS)s
	@kubectl wait clusters.postgresql.cnpg.io/$(POSTGRES_CLUSTER_NAME) \
		--namespace $(POSTGRES_NAMESPACE) \
		--for=condition=ContinuousArchiving \
		--timeout=$(RESTORE_TIMEOUT_SECONDS)s
