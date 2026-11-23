# Crane Fullsend pilot transfer analysis

## Summary

The pilot contains useful contributor tooling, E2E guidance, and a review
reporting policy. Its provider configuration and sandbox restrictions belong
to the earlier experiment and should not replace the selected Crane setup.

The recommended next change is to port the shared verification commands from
pilot PR #7. Continue the E2E skill and ticket-guard work through their existing
upstream PRs, #1045 and #1113. The pilot's medium review threshold is a small,
independent configuration decision.

Several open pilot PRs have already been implemented upstream. The remaining
product candidates are the `HasFilesRecursively` correction and CRD provenance
reconciliation. They need separate product PRs rather than inclusion in the
Fullsend installation.

## Comparison scope

Analysis date: November 20, 2026.

| Source | Revision |
| --- | --- |
| Pilot `main` | `7977fbb01054a43733b3956519b733675f14a93b` |
| Original Crane baseline retained in the pilot history | `bf05016e4ec1b422dc07cbc10c7c62024fcb8f0d` |
| Upstream Crane `main` | `bff861f66341b166bb9082164d7d225fc7d40d54` |
| Published installation PR #1155 head | `13057085bba75dc8a9079cd99384ceaaf8bda619` |

The pilot is a standalone repository with inherited Crane history, not a
GitHub fork. Its main-branch delta from the original Crane baseline changes
45 paths. It contains ten first-parent commits after that baseline, including
setup, CI pruning, configuration, and merged pilot PRs.

The comparison also includes all seven open pilot PRs and the local prepared
Crane working tree. The local tree already replaces the six harness wrappers
with direct, integrity-pinned URL sources and keeps prioritize request-only.
Those local changes are separate from the published PR head above.

No target implementation or configuration was changed for this analysis.

## Recommended transfers

### 1. Shared cluster-free verification commands

Source: [pilot PR #7](https://github.com/aufi/crane-fullsend-pilot/pull/7),
merged as `2183415ea4fae41a2707f361daaded02bb5623fa`.

The pilot adds:

- `make build`, building all packages and the local Crane binary.
- `make test-unit`, deriving packages from `go list ./...` and excluding live
  suites while retaining `e2e-tests/config`, `framework`, and `utils`.
- `make test-e2e-compile`, compiling E2E packages with `-run '^$'`.
- `make fmt-check`, checking tracked Go files without rewriting them.
- Optional verbose test and atomic-coverage arguments.
- Consistent instructions in `AGENTS.md`, `CONTRIBUTING.md`, README files,
  and development guides.

This is the highest-priority transfer. Current Crane contributor instructions
still recommend unqualified `go test ./...`, which also runs cluster-backed
Ginkgo suites. The current Makefile contains only minikube lifecycle targets.
The current Go CI package filter excludes `e2e-tests/framework` and
`e2e-tests/config`, then explicitly adds only `e2e-tests/utils`.

The pilot did not complete the CI integration either. Its Go workflow retains
that older package filter and does not invoke the new Make targets. Porting
the Makefile alone will not improve CI coverage of framework helpers.

There is already local, untracked work in the target checkout:

- `hack/unit-packages.sh` also excludes an exact `e2e-tests/tests` package and
  empty entries, in addition to the pilot's subtree exclusion.
- `hack/fmt-check.sh` uses NUL-delimited Git output, preserves Git errors, and
  handles filenames containing whitespace or newlines.
- `hack/verification_test.go` is also present as untracked work and needs to be
  reviewed with that tooling change.

Use those existing local versions as inputs. Do not overwrite them with the
older pilot scripts. Preserve executable mode for the package-selection
script, which the Makefile invokes directly.

Port the contributor documentation selectively. Preserve upstream badges,
active E2E workflows, release-branch descriptions, and the new Fullsend guide.
Remove the pilot banner and all claims that live E2E workflows are absent.

The pilot's formatting check currently reports existing formatting differences.
Account for that baseline before making a whole-repository format check a
required gate. Do not mix broad formatting changes into the tooling transfer.

### 2. Crane E2E skill through existing upstream PR #1045

Source: [pilot PR #11](https://github.com/aufi/crane-fullsend-pilot/pull/11).
Existing upstream work: [Crane PR #1045](https://github.com/migtools/crane/pull/1045),
open at `502304b414b668d2fcef5c80ee05a9d8eb5ba9c7`.

The skill and usage guide provide concrete instructions for synthetic exports,
framework reuse, cleanup registration, transient resource observation, PVC
usage checks, OpenShift differences, plugin versions, and target-side assertions.
These remain useful for Fullsend with the Claude Code runtime.

PR #1045 already contains both files. Its contents differ from the pilot:
the upstream version describes active CI and uses direct Go verification
commands, while the pilot version refers to the new Make targets and the
pilot's missing live E2E workflows.

Update the existing upstream PR rather than creating another copy in #1155.
Combine the applicable guidance with the shared commands once those commands
exist. Account for the target's current `tier2` suite as well as tier0/tier1.
Every recommendation about suite flags, compilation, and bootstrap files must
cover the current suite layout.

### 3. Medium review finding threshold

Source: [pilot PR #23](https://github.com/aufi/crane-fullsend-pilot/pull/23),
configuration commit `ef03fabc71d477fc32e8023f38cdbe2ba51493bd`.

The pilot sets `REVIEW_FINDING_SEVERITY_THRESHOLD: "medium"` in both the runner
and sandbox environments. This filters low-severity findings from published
reviews without changing the reviewer persona roster. It is a reporting
policy, not a demonstrated reduction in model work or inference cost.

The target currently inherits the v0.57.0 fleet threshold, `low`. If the pilot's
reduced review noise is desired, add an inline override to the existing review
entry. Fullsend v0.57.0 supports this without recreating a local wrapper:

```yaml
    harness:
      env:
        runner:
          REVIEW_FINDING_SEVERITY_THRESHOLD: "medium"
        sandbox:
          REVIEW_FINDING_SEVERITY_THRESHOLD: "medium"
```

Retain the existing pinned `source`, inherited model selection, and other
review settings. Run Fullsend lint after adding the override. This remains a
decision for the maintainer because the selected installation otherwise keeps
upstream defaults.

### 4. Avoid duplicate Go CI runs

Source: pilot commit
[`350846d`](https://github.com/aufi/crane-fullsend-pilot/commit/350846d34fbcb02f9b1b34405dd66b27c0badc7e).

The pilot changes `on: [push, pull_request]` to pushes on `main` plus PR events.
The target still uses the unrestricted pair, so a same-repository agent branch
with an open PR can cause both push and PR builds.

The idea is useful, but production Crane also maintains release branches.
Agree on the supported branch patterns before copying the pilot's main-only
filter. Coordinate this with the shared verification-command CI update.

## Work already proposed upstream

### Ticket-guard is already PR #1113

Pilot source: commit `ea75203cf62540bb6b3d26292d5870aafbb61c29`.
Existing upstream work: [Crane PR #1113](https://github.com/migtools/crane/pull/1113),
open at `028e2b554afb1c7c646e8c784ea8c93dec2c4705`.

All four Git blob IDs match between the pilot and that upstream PR:
`ticket_guard.py`, its tests, its documentation, and `ticket-guard.yml`.
There is no additional pilot delta to port for this feature.

Its behavior is narrower than a merge gate:

- A PR needs a same-repository GitHub issue reference or an MTA Jira URL.
- An issue needs an MTA Jira URL. The notice suggests the `jira` label when
  the issue does not have one.
- The script updates or removes one notification comment.
- Missing links do not fail the job. Jira ticket existence is not checked.

Resolve these concrete points in #1113 before adoption:

1. The notification contains a real-looking example Jira URL ending in
   `MTA-8073`. Pilot PR #21 explicitly says it derived its test identifier from
   the ticket-guard prompt and created `mta_8073_...` accordingly. Use a clearly
   marked placeholder and tell agents not to treat notification examples as
   task metadata.
2. The workflow still uses `pull_request_target`. Fullsend v0.57.0 release notes
   announce GitHub's public-repository default block from December 2. Review
   the trigger and trusted-code execution design for this separate workflow;
   changing only the Fullsend shim does not migrate ticket-guard.
3. Its own documentation identifies write-token limitations on fork PR review
   events. Preserve that distinction when redesigning delivery of notices.
4. Ensure its Python unit tests are run by CI. Neither the pilot's Go workflow
   nor ticket-guard's workflow currently runs them.

### CLAUDE.md bridge is optional

The pilot adds a one-line `CLAUDE.md` containing `@AGENTS.md`. It is useful for
local Claude Code sessions to share the repository's rules.

Fullsend v0.57.0 already injects a bridge for repositories with `AGENTS.md` and
no `CLAUDE.md`, according to its Claude runtime documentation. The file is
therefore not required to make this Fullsend installation work. Include it in
the contributor-guidance transfer if local Claude usage should follow the same
entry point explicitly.

### CODEOWNERS needs production ownership

The pilot's `.github/CODEOWNERS` names `@aufi` for workflow, Fullsend, and
instruction paths. The target has a Prow-style root `OWNERS` file, but no
tracked `.github/CODEOWNERS`.

If GitHub CODEOWNERS review is wanted, choose the production maintainers or
team and the relevant branch-rule configuration. Copying the personal pilot
owners verbatim does not establish the intended organization ownership.

## Open pilot PR inventory

The pilot has seven open PRs. Their absence from pilot `main` does not mean
their behavior is absent from current Crane.

| Pilot PR | Target state | Recommendation |
| --- | --- | --- |
| [#5, DeploymentConfig E2E](https://github.com/aufi/crane-fullsend-pilot/pull/5) | Current Crane contains `deploymentconfig_conversion_test.go`, merged in [#1042](https://github.com/migtools/crane/pull/1042) | Do not copy the old test or its fallback download of an unpinned plugin. |
| [#9, plugin directory permissions](https://github.com/aufi/crane-fullsend-pilot/pull/9) | Current Crane has the directory creation/chmod correction and special-bit preservation from [#1122](https://github.com/migtools/crane/pull/1122) | Already implemented. |
| [#13, automatically collected CRDs](https://github.com/aufi/crane-fullsend-pilot/pull/13) | Export provenance sidecar and apply-time reconciliation are absent; upstream [issue #1114](https://github.com/migtools/crane/issues/1114) is open | Consider as a separate design and product change. |
| [#15, slash-separated Kustomize references](https://github.com/aufi/crane-fullsend-pilot/pull/15) | Current writer already uses `path.Join`; [#1119](https://github.com/migtools/crane/pull/1119) and follow-up [#1121](https://github.com/migtools/crane/pull/1121) are merged | Already implemented. |
| [#20, HasFilesRecursively](https://github.com/aufi/crane-fullsend-pilot/pull/20) | Current helper still searches the rendered listing for `(no files)` | Good small separate bug-fix candidate with regression tests. |
| [#21, transfer-pvc checksum E2E](https://github.com/aufi/crane-fullsend-pilot/pull/21) | `Verify` flag plumbing and a checksum scenario already exist in [#1054](https://github.com/migtools/crane/pull/1054), `tier1/mta_887_verify_flag_checksum_test.go` | Compare any missing assertions individually; do not add a duplicate tier0 scenario. |
| [#22, restore E2E workflows](https://github.com/aufi/crane-fullsend-pilot/pull/22) | Restores a copy of upstream CI at `52412dfcf6d102795d49536eaeb73fc806eb87e6`; the target already has that infrastructure | Do not transfer restoration or pilot-specific omission of Slack jobs. |

### HasFilesRecursively correction

Current target `e2e-tests/utils/utils.go` computes file presence from
`!strings.Contains(listing, "(no files)")`. A real filename such as
`report (no files).yaml` produces the wrong boolean.

Pilot #20 derives the boolean from the discovered file list and keeps text
formatting separate. It includes cases for marker-like filenames, nested
directories, empty trees, and missing paths. The issue is still present in the
target code inspected. A title search found no dedicated upstream PR for this
correction; recheck before opening one.

### CRD provenance reconciliation needs a separate review

Pilot #13 adds `.crane-metadata.json` export provenance, copies it through
transform stages, and filters final output to remove automatically collected
CRDs when no matching Group/Kind remains. It retains explicit CRDs and leaves
legacy exports without metadata unchanged.

This is an export/transform/apply behavior change spanning twelve files, not
agent setup. Review the sidecar schema, deterministic output, partial-stage
re-runs, explicit versus automatic CRD handling, and how filtering remains
visible to users. The patch also removes `output/resources` before splitting
new output, which deserves its own output lifecycle and failure-path review.
The observed build/unit/lint checks do not establish live-cluster behavior.

### Checksum coverage has potential incremental improvements

The upstream MTA-887 test already proves corruption persists without `--verify`
and is repaired with it. Pilot #21 adds explicit stat assertions for source
and tampered destination size/mtime, a different-size control file, and a
framework rejection of `Verify` combined with cloud storage.

Evaluate those as focused improvements to current tests or helpers. Confirm
the intended product contract before rejecting an argument combination only
at the E2E framework boundary. The pilot's PR checks show build/unit/lint
success, but its main branch does not run live E2E workflows. PR #22's own
direct and indirect tier jobs failed, so it is not evidence that the new
checksum scenario has passed live CI.

## Pilot settings that should not replace the selected setup

- Keep Fullsend and fleet v0.57.0, Claude Code, Vertex WIF, repository variables,
  and upstream Opus/Sonnet/Haiku selection. The pilot still uses v0.55.0,
  pi, EnMaaS/DeepSeek, and an API key.
- Keep the selected automatic triage/code/review/fix behavior. The pilot's
  manual-only triage and `TRIAGE_AUTO_CODE: "off"` were staging choices.
- Keep retro enabled and prioritize request-only. The pilot disables both.
- Keep issue targets scoped as selected for Crane. The pilot additionally
  allows `fullsend-ai/fullsend` issue creation.
- Keep the v0.57.0 `pull_request` shim. The pilot still has the older trigger.
- Preserve current release, E2E, notification, and issue workflows. The pilot
  intentionally deleted them to reduce sandbox activity.
- Leave `PILOT.md`, its AGENTS banner, disposable-repository warnings, and
  `FULLSEND_ENMAAS.md` in the historical experiment. They describe a different
  repository and provider.

## Proposed execution order

1. Complete #1155 using the already selected deployment configuration.
2. Prepare one contributor-tooling change from pilot #7, integrating existing
   local helper work and updating the documented commands consistently. Decide
   the CI package-selection and duplicate-build changes with that work.
3. Refresh and review existing upstream E2E skill PR #1045 against current
   suites and the selected verification commands.
4. Decide whether to use the medium review threshold. This can be a small
   independent edit to `agents[name=review].harness` in config.
5. Continue ticket-guard in #1113 with the example-ticket and workflow changes.
6. Port the `HasFilesRecursively` fix separately. Plan CRD provenance against
   issue #1114 as independent product work.

## Checks performed for this analysis

- Inspected the pilot main-branch delta from its inherited Crane baseline,
  first-parent history, all pilot PR metadata, and all seven open PR file lists.
- Compared current target source and relevant upstream PRs, including blob-ID
  equality for all four ticket-guard files in upstream #1113.
- Ran the pilot's Python tests with
  `python3 -B -m unittest discover -s .github/scripts -p 'test_*.py'`.
  All 22 tests passed with mocked API operations.
- Ran actionlint on the pilot ticket-guard workflow. It passed syntax checks;
  this does not resolve the trigger migration or fork-event limitations.
- Ran `make fmt-check` in the pilot. It correctly reported existing unformatted
  tracked Go files and exited non-zero without rewriting them.

No live clusters, agents, or model requests were started. The target working
tree was inspected without modifying it.
