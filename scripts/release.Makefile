#
# Variables
#

RELEASE_VERSION ?=
RELEASE_NAME ?=
RELEASE_COMMIT_SHA ?=
RELEASE_URL ?= https://github.com/ITISFoundation/osparc-ops-environments/releases/new

_URL_SPACE := %20

RELEASE_PROD_TAG = v$(RELEASE_VERSION)
RELEASE_PROD_TITLE = v$(RELEASE_VERSION)
RELEASE_STAGING_TAG = staging_$(RELEASE_NAME)$(RELEASE_VERSION)
RELEASE_STAGING_TITLE = Staging$(_URL_SPACE)$(RELEASE_NAME)$(_URL_SPACE)$(RELEASE_VERSION)

#
# Public / Exposed targets
#

.PHONY: release-prod
release-prod: \
	guard-semver-RELEASE_VERSION \
	guard-commit-sha-RELEASE_COMMIT_SHA
release-prod: ## Print production release link (RELEASE_VERSION, RELEASE_COMMIT_SHA)
	@echo "$(call release_link,$(RELEASE_PROD_TAG),$(RELEASE_PROD_TITLE),0)"

.PHONY: release-staging
release-staging: \
	guard-alnum-RELEASE_NAME \
	guard-positive-integer-RELEASE_VERSION \
	guard-commit-sha-RELEASE_COMMIT_SHA
release-staging: ## Print staging release link (RELEASE_NAME, RELEASE_VERSION, RELEASE_COMMIT_SHA)
	@echo "$(call release_link,$(RELEASE_STAGING_TAG),$(RELEASE_STAGING_TITLE),1)"

#
# Helpers
#

# $(call release_link,<tag>,<url-encoded title>,<prerelease 0|1>)
define release_link
$(RELEASE_URL)?tag=$1&title=$2&target=$(RELEASE_COMMIT_SHA)&prerelease=$3
endef

guard-semver-%:
	@echo "$($*)" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$$' || { \
		echo "Argument '$*' must look like 1.2.3. TIP: make <rule> $*=1.2.3"; exit 1; }

guard-positive-integer-%:
	@echo "$($*)" | grep -Eq '^[1-9][0-9]*$$' || { \
		echo "Argument '$*' must be a positive integer. TIP: make <rule> $*=1"; exit 1; }

guard-alnum-%:
	@echo "$($*)" | grep -Eq '^[A-Za-z0-9]+$$' || { \
		echo "Argument '$*' must be letters and digits only. TIP: make <rule> $*=Sprint"; exit 1; }

guard-commit-sha-%:
	@echo "$($*)" | grep -Eq '^[0-9a-f]{40}$$' || { \
		echo "Argument '$*' must be a full 40-character commit SHA."; \
		echo "TIP: list the current main commit: git ls-remote origin main"; exit 1; }
