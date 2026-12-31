# to be executed on kubernetes control nodes
REPO_BASE_DIR := $(shell git rev-parse --show-toplevel)

include ${REPO_BASE_DIR}/scripts/common.Makefile

#
# Vars
#

export CONFIG_DIR := $(shell dirname $(REPO_CONFIG_LOCATION))

# Note on HELM_DIFF_USE_UPGRADE_DRY_RUN:
# helm-diff renders with `helm template` by default, where `lookup` and API
# capabilities resolve empty - charts using them would show permanent phantom diffs.
# See https://github.com/databus23/helm-diff/issues/253
HELMFILE_ENV := HELM_DIFF_USE_UPGRADE_DRY_RUN=true HELM_DIFF_OUTPUT_CONTEXT=5

# Retry failed Helm repo add/update and registry login commands; set to 0 to disable retries.
HELMFILE_REPO_RETRIES ?= 3
HELMFILE_ENV += HELMFILE_REPO_RETRIES="$(HELMFILE_REPO_RETRIES)"

# Example of usage:
# make helmfile-template HELMFILE_EXTRA_ARGS='--debug'
HELMFILE_EXTRA_ARGS ?=

# Shortcut for the common case `--selector name=<release>`.
# Example: make helmfile-diff RELEASE=traefik
RELEASE ?=
# Strip a trailing `/` so shell completion of the chart directory can be used (RELEASE=traefik/)
override RELEASE := $(patsubst %/,%,$(strip $(RELEASE)))
ifneq ($(strip $(RELEASE)),)
override HELMFILE_EXTRA_ARGS += --selector 'name=$(RELEASE)'
endif

HELMFILE := $(HELMFILE_ENV) helmfile $(HELMFILE_EXTRA_ARGS)

# Arguments of the helmfile subcommand, e.g. additional value files.
# Example: make helmfile-sync RELEASE=postgres HELMFILE_COMMAND_ARGS='--values /path/values.yaml'
HELMFILE_COMMAND_ARGS ?=

TRIVY_TEMPLATES_DIR ?= /tmp/rendered-helm-templates

#
# Helpers
#

.PHONY: .helmfile-%
.helmfile-%: helmfile.yaml.gotmpl \
			 helmfile_environment.deployment.yaml \
			 helmfile_environment.shared_ops.yaml
	set -a; source $(REPO_CONFIG_LOCATION); set +a; \
	$(HELMFILE) --file helmfile.yaml.gotmpl $* $(HELMFILE_COMMAND_ARGS) --environment default

.PHONY: .confirm-action
.confirm-action:
	@$(call confirm_action)

#
# Artifacts
#

helmfile_environment.deployment.yaml:
	cp $(CONFIG_DIR)/helmfile_environment.yaml $@

$(TRIVY_TEMPLATES_DIR):
	# generate helm templates for trivy scanning
	@rm -rf $(TRIVY_TEMPLATES_DIR)
	@$(MAKE) --no-print-directory helmfile-template \
		HELMFILE_EXTRA_ARGS="--output-dir $(TRIVY_TEMPLATES_DIR) \
							 --output-dir-template={{.OutputDir}}/{{.Release.Name}}"

#
# Public / Exposed targets
#

.PHONY: helmfile-apply
helmfile-apply: .helmfile-apply ## Deploy apps (if there are changes)

.PHONY: helmfile-diff
helmfile-diff: .helmfile-diff ## Show changes in apps's configuration

.PHONY: helmfile-template
helmfile-template: .helmfile-template ## Render apps's templates

.PHONY: helmfile-lint
helmfile-lint: .helmfile-lint ## Lint apps

.PHONY: helmfile-sync
helmfile-sync: .helmfile-sync ## Deploy apps even if no changes (don't use unless you know why)

.PHONY: helmfile-test
helmfile-test: .helmfile-test ## Run Helm tests for deployed releases

.PHONY: helmfile-destroy
helmfile-destroy: guard-RELEASE .confirm-action .helmfile-destroy
helmfile-destroy: ## Delete a particular helmfile release

.PHONY: helmfile-list
helmfile-list: .helmfile-list ## List all releases managed by helmfile

.PHONY: trivy-scan
trivy-scan: $(TRIVY_TEMPLATES_DIR)
trivy-scan: ## Scan rendered helm templates for vulnerabilities
	# Scan templates with trivy
	@trivy config \
		--config-data $(REPO_BASE_DIR)/charts/.trivy-config \
		--ignorefile $(REPO_BASE_DIR)/charts/.trivyignore.yaml \
		--severity MEDIUM,HIGH,CRITICAL \
		--exit-code 1 \
		$(TRIVY_TEMPLATES_DIR)
