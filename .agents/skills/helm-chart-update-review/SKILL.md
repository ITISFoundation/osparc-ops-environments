---
name: helm-chart-update-review
description: Use when reviewing a pull request from Renovate that changes charts/*/Chart.yaml, charts/*/Chart.lock or charts/helmfile.yaml.gotmpl; reviews the Helm chart bump and gives a merge verdict, without changing files.
---

Review the Helm chart bump in a Renovate PR and give a merge verdict.
Read-only: report findings, never edit files.

A chart is pinned in one of two places:

- **Wrapper chart**: dependency in `charts/<release>/Chart.yaml` and
  `Chart.lock`; values and templates next to it.
- **Helmfile release**: `chart:` + `version:` in
  `charts/helmfile.yaml.gotmpl`; values in the files the release lists.
  One chart can back several releases (e.g. `app-template`); each is affected.

## Rules

- Input: the pull request under review, or a PR URL. Neither: stop and ask.
- Every claim about upstream links its source; quote the line for each
  breaking change.
- A check you cannot run is `unavailable: <what>`; continue with the rest.

## Verdicts

- `may merge`: every gate passed.
- `needs changes`: required changes found.
- `needs manual check`: no finding, but a gate is unavailable.
- `do not merge`: security finding.

## Steps

1. **Scope**: chart, upstream repo, old → new version, where it is pinned,
   every affected release. For wrapper charts, `Chart.lock` matches
   `Chart.yaml` (version, repository).
2. **Security**: repo not transferred, renamed or archived; no advisory
   (GitHub, osv.dev); release published by the usual publisher, tag commit
   on the default branch; no unexplained changes to workflows, publish
   config or maintainers between the two tags.
3. **Chart changes**: per version between old and new, breaking changes
   marked. Diff upstream `values.yaml` at both tags; note every renamed,
   removed or retyped key.
4. **Image changes**: only if upstream `appVersion` changed. Per image tag,
   breaking changes, deprecations and renamed or removed metrics.
5. **Workspace impact**: search the affected releases' values, templates,
   alert rules and dashboards for every key and metric from steps 3–4.
   Each hit is a required change with the concrete edit. Proposals stay
   within chart versions and the values/templates compatibility needs;
   never `appVersion` or the wrapper chart's `version`.
6. **Validation**: only with the PR head checked out and `.config.location`
   pointing at `charts/.deployments/ci/repo.config`; never with a live
   deployment's credentials. In `charts/`, per affected release:
   `make helmfile-lint RELEASE=<release>`, then
   `make helmfile-template RELEASE=<release>`. A failure is a finding.

## Report

Headings in this order, one finding per bullet:

- `### Verdict`: the verdict, then one bullet per gate: security,
  workspace impact, validation.
- `### Chart`: `<name>, <old> -> <new>`, affected releases
- `### Breaking changes`: from steps 3–4 with quoted source; or `none`
- `### Required changes`: from step 5; or `none`
- `### Security`: from step 2
- `### Validation`: commands and result; or `unavailable`
- `### Unavailable checks`: or `none`
