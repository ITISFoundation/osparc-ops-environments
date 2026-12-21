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
   removed, retyped or changed-default key.
4. **Image changes** (always, never skipped): list every container image
   the chart deploys at the old and the new version, wherever it is set:
   `appVersion`, image `repository`/`tag`/`digest` keys in upstream
   `values.yaml`, defaults in templates, `artifacthub.io/images`, and
   subcharts. Apply this workspace's values, then compare the complete
   effective reference (`repository`, `tag`, `digest`): a value we pin is
   unchanged, an upstream digest we do not pin is not. For every image
   whose reference changed, from its own release notes: breaking changes,
   deprecations, and renamed or removed metrics. No image changed:
   say so with the evidence. Images not determinable: `unavailable`.
5. **Workspace impact**: search the whole repository for every changed
   key and metric from steps 3–4 by its exact name; a consumer can live in
   another chart (a dashboard reading a metric the bumped chart exposes).
   Decide each hit against the upstream change: a supported deprecation,
   or an override that already matches the new type, is compatible.
   Incompatible hits are required changes with the concrete edit; list the
   others with the reason they are fine. Proposals stay within chart
   versions and the values/templates compatibility needs; never
   `appVersion` or the wrapper chart's `version`.
6. **Validation**: the results of the pull request's CI checks:
   `helmfile-static-checks` lints and renders every release, and the
   `deploy` job of "Deploy charts on local k8s cluster" installs them on
   a local cluster, which catches failing CRDs, image pulls and pods that
   rendering cannot. On failure, quote the error from the log and name the
   affected release. A check pending or missing: `unavailable`.

## Report

The report is the review's output: post it in full as the review
summary, never shortened to a one-line verdict. Every heading below
appears, in this order, even when its content is `none` or
`unavailable`; one finding per bullet.

- `### Verdict`: the verdict, then one bullet per gate: security,
  images, workspace impact, validation.
- `### Chart`: `<name>, <old> -> <new>`, affected releases
- `### Image changes`: one bullet per image,
  `<image>: <old tag> -> <new tag>` with where it is set and whether our
  values pin it; or `no image change` with evidence
- `### Breaking changes`: from steps 3–4 with quoted source; or `none`
- `### Required changes`: incompatible hits from step 5; or `none`. Below
  them, `Compatible hits`: each other hit with the reason it is fine
- `### Security`: from step 2
- `### Validation`: result per check, with the quoted error on failure;
  or `unavailable`
- `### Unavailable checks`: or `none`
