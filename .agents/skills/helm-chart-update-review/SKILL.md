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
4. **Image changes** (never skipped): list every image the chart deploys
   (`appVersion`, image keys in `values.yaml`, subcharts, etc.) with our
   values applied, as old -> new (`repository`, `tag`, `digest`). Per
   changed image, from its release notes: breaking changes, deprecations,
   renamed or removed metrics. No change: show the evidence.
5. **Workspace impact**: search the whole repository by exact name for
   everything changed in 3–4 (e.g. values keys, metric references, doc
   links containing version numbers). Decide each hit from the upstream
   docs (upgrade notes, migration guide), linked: compatible (say why)
   or a required change (give the edit). Never propose changing
   `appVersion` or the wrapper chart's `version`.
6. **Validation**: read the head commit's checks with the available
   GitHub tools (`gh pr checks <PR>` or the GitHub MCP server). Checks
   whose workflow job lints, renders, scans or installs the charts are
   gates; others are listed only. Failed: quote the error from the job
   log and name the release. Pending: check once more before reporting;
   still pending or missing: `unavailable` (re-request the review once
   CI is done).

## Report

The report is the review's output: post it in full as the review
summary, never shortened to a one-line verdict. Every heading below
appears, in this order, even when its content is `none` or
`unavailable`; one finding per bullet. Also post each required change
as an inline comment on the line it concerns (e.g. in `Chart.yaml`);
review tools that rewrite the summary keep inline comments.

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
- `### Validation`: one bullet per gate check (passed, failed with the
  quoted error, or `unavailable`), then the other checks
- `### Unavailable checks`: or `none`
