---
name: helm-chart-update-review
description: Review a Renovate PR that bumps a Helm chart under charts/ (wrapper Chart.yaml dependency or helmfile release) and give a merge verdict, without changing files.
---

Review the Helm chart bump proposed in a Renovate PR. Read-only: this skill
inspects and reports, it leaves every file as it is.

A chart is pinned in one of two places:

- **Wrapper chart**: dependency in `charts/<release>/Chart.yaml`, its values and templates next to it.
- **Helmfile release**: `chart:` + `version:` in `charts/helmfile.yaml.gotmpl`, its values in the files the release lists. One chart can back several releases (e.g. `app-template`); each one is affected.

## Rules

- Input: one Renovate PR URL, optionally followed by a report file path.
  Missing or unreadable URL: STOP and ask.
- Report file path given: write the final report there, on STOP too.
- Print `## Step N: <title>` before each step.
- Link every external claim; if unreachable, write `unavailable: <what>`.
- Only STOP conditions end the run early.

## Steps

1. **Read PR**: chart name, upstream repo, old/new version, where it is pinned (wrapper chart or helmfile release) and every affected release.
2. **Security check** (GitHub, osv.dev): repo not transferred/renamed/archived; no advisory or compromise report; new tag on default branch by usual publisher; no unexplained changes to `.github/workflows`, publish config or maintainers between versions.
3. **Chart changes**: one bullet per chart version (`<old> -> <new>`), breaking changes marked. Max 10, then `…`.
4. **Image changes**: only if upstream `appVersion` changed: one bullet per image tag (`<old> -> <new>`). From release notes, flag breaking changes, deprecations and renamed/removed metrics that affect this workspace (values, templates, collector/alert configs, dashboards). Max 10, then `…`.
5. **Required changes**: per inspected file of every affected release (`Chart.yaml` or its `helmfile.yaml.gotmpl` entry, `values*.yaml.gotmpl`, `templates/`, `files/`), list applicable step 3/4 items with the concrete edit. Include other references to the old version (e.g. pinned doc links). Change only chart versions and values/templates needed for compatibility; `appVersion` and the wrapper chart's `version` stay as they are.
6. **Validate PR as is**: the working tree must be the PR head and `.config.location` must already point at `charts/.deployments/ci/repo.config` with synthetic credentials only; otherwise STOP and report validation as unavailable. Never render using a live deployment's credentials. In `charts/`, for every affected release, run `make helmfile-lint RELEASE=<release>`, then `make helmfile-template RELEASE=<release>`. A failure is a finding for the report.
7. **Merge verdict**: decide from the evidence, not from the version jump alone. `may merge` only when every gate holds: security check clean (step 2), validation passed (step 6), no required changes (step 5). Otherwise `do not merge` for a security finding, else `needs changes` (or `merge with follow-up` when a non-blocking item needs a separate change).

## Report

Each section is a heading with one finding per bullet:

- `### Chart`: `<name>, <old> -> <new>`
- `### Chart version changes`: from step 3
- `### Image version changes`: from step 4, with workspace impact; or `no image change`
- `### Security check`: repo state, advisories, publisher, workflow/config diff
- `### Required changes`: from step 5; or `none`
- `### Validation`: command, pass/fail
- `### Unavailable checks`: or `none`
- `### Merge verdict`: LAST section, the verdict, then each gate from step 7 as one bullet: security, validation, required changes.
