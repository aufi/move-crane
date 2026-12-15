# Fullsend in Crane

The diagram shows how `migtools/crane` currently uses Fullsend in its simplest workflow. Fullsend triages issues and reviews pull requests automatically. Request implementation with `/fs-code` on an issue or fixes with `/fs-fix` on a pull request.

See the [Fullsend configuration in `migtools/crane`](https://github.com/migtools/crane/blob/main/.fullsend/config.yaml).

![Fullsend workflow in Crane, from issue triage to a reviewed pull request](fullsend-workflow.png)

## Activity log

This directory records Fullsend evaluation, pilot work, validation, and deployment for Crane. Entries are ordered newest first and draw on the local Git history and the Markdown documents linked below.

Dates refer to the documented activity when available. Commit references identify when the records were saved here, which can be later. Planning entries describe decisions and proposed work; deployment and validation entries report the evidence recorded in their source documents.

### 2026-12-15

#### Crane v0.59.0 upgrade prepared

- Updated both workflow commit pins and all six fleet harness URLs and SHA-256 hashes from v0.57.1 to v0.59.0 in the local Crane checkout. Kept the existing model assignments.
- Added Fullsend's automatic fork PR review workflow for authors with triage permission or higher. GitHub may require approval of the fork workflow run. `/fs-review` remains available, and retro still runs only on request.
- Expanded `tracker.github.allowed_targets` from `migtools/crane` to the entire `migtools` organization. The GitHub App still needs access and permission to create issues in each destination repository.
- Updated the Crane guides, including the `contents: write` permission update an organization administrator must accept for the review App to resolve threads.
- Fullsend v0.59.0 lint resolved all six harnesses with upstream warnings and no errors. `actionlint` and `git diff --check` passed. The Crane changes remain uncommitted; deployment and live validation are pending.

Sources: [Fullsend v0.58.0 release](https://github.com/fullsend-ai/fullsend/releases/tag/v0.58.0), [Fullsend v0.59.0 release](https://github.com/fullsend-ai/fullsend/releases/tag/v0.59.0), and [Fleet v0.59.0 release](https://github.com/fullsend-ai/agents/releases/tag/v0.59.0).

### 2026-12-03

- Documented how to give the Fullsend coder access to disposable minikube clusters in `migtools/crane`. In the pilot, a [live run](https://github.com/aufi/crane-fullsend-pilot/actions/runs/47148244392) built Crane inside the sandbox and passed the focused group/kind export test. See the [upstream implementation guide](FULLSEND_MINIKUBE_E2E_UPSTREAM_GUIDE.md).

### 2026-12-02

- Planned a dedicated OpenShift test cluster with an ARC runner scale set for the Crane pilot. Identified Fullsend's remote OpenShell mode as a way to try ARC without running Podman and systemd inside the runner pod. See the [OpenShift and ARC pilot plan](FULLSEND_OPENSHIFT_ARC_PILOT.md).

### 2026-11-24

#### OpenAI inference gateway investigated

- Identified the fleet's agentgateway service on Cloud Run, GitHub OIDC authentication, and repository-ID-based model allowlist in `fullsend-ai/org`.
- Verified Crane's repository IDs and confirmed it is absent from the published allowlist. Documented the operator enrollment/deployment steps and the two review-persona changes needed in Crane.
- Linted a complete gateway configuration candidate and checked local gateway status. Live authorization depends on operator approval and deployment.

Source: [OpenAI gateway findings and Crane setup](FULLSEND_CRANE_OPENAI_GATEWAY_SETUP_2026-11-24.md).

#### Crane v0.57.1 upgrade prepared

- Updated both Fullsend workflow commit pins and all six fleet harness URLs and integrity hashes in the local Crane checkout.
- Reviewed the new Claude persona-routing support, pi 1.6.0 sandbox images, and the fleet's native Sonnet 5.5 pin. Retained the selected mixed-model pi review.
- Updated the operating guides and passed v0.57.1 lint and actionlint. Deployment and live validation of the new runtime/model configuration remain pending.

Source: [upgrade changes and deployment steps](FULLSEND_CRANE_UPGRADE_2026-11-24.md).

#### Model assignments compared with upstream Fullsend

- Compared upstream's current role-specific Claude, pi, Gemini, and GPT configuration with the pinned Crane installation.
- Recommended Sonnet parent agents first, followed by pi review with Gemini auxiliary personas and Vertex Opus for correctness, security, and challenger. Upstream's GPT routing requires separate gateway enrollment.
- Linted a complete candidate against Fullsend v0.57.0. Live model/runtime comparisons remain pending.

Source: [model-role comparison and recommended changes](FULLSEND_CRANE_MODEL_ROLES_COMPARISON_2026-11-24.md).

#### Upstream agent runs and token consumption analyzed

- Inventoried all 55 available Fullsend workflow runs in `migtools/crane` and downloaded their exact log archives and all seven agent artifacts.
- Identified seven completed inference runs with 8,503,630 recorded tokens and USD 11.56235635 in runtime-reported cost. Two reviews account for 74.5% of that cost.
- Traced avoidable work to large model-generated reviewer prompts, broad specialist dispatch, repeated triage after issue edits, convention discovery, and output-directory and shell-scanner errors.
- Verified proposed parent model/effort overrides, manual triggers, and a per-file persona removal with Fullsend v0.57.0 lint. Live cost/quality comparisons remain to be run.

Sources: [token analysis and recommendations](FULLSEND_CRANE_TOKEN_ANALYSIS_2026-11-24.md), [complete run inventory and exact-log locations](FULLSEND_CRANE_RUN_INVENTORY_2026-11-24.md).

### 2026-11-23

#### Fullsend deployed to upstream Crane

- Recorded the merge of [migtools/crane#1155](https://github.com/migtools/crane/pull/1155) into `main` at 14:14:17 UTC, commit `bc4cf4f33e79fd86c20fab1e297e21ad6798c344`.
- Deployed Fullsend and fleet agents v0.57.0 with the Claude Code runtime, Vertex AI in `global`, central ITPC WIF, and the managed GitHub App token mint. The upstream installation replaces the personal pilot as the active installation.
- Enabled triage, review, code, fix, retro, and prioritize. Triage auto-code is off. Review publishes medium-or-higher findings and temporarily converts positive verdicts to comments requiring manual review. Prioritize runs only on request.
- Used directly referenced, integrity-pinned upstream agent sources and upstream model selection, including Opus 5.5, Sonnet 4.6, and Haiku 4.5. Both Fullsend workflows reuse the `VERTEX_PROJECT_ID` and `VERTEX_WIF_PROVIDER` repository variables.
- Updated the installation plan to distinguish the merged configuration from the earlier Sonnet-only proposal. Live Fullsend agent execution, token minting, delegated model selection, and long-running credential refresh remain pending validation.

Sources: [deployment record](FULLSEND_CRANE_DEPLOYMENT_2026-11-23.md), [updated plan and historical outline](FULLSEND_ENMAAS_PLAN.md).

Recorded in commit [`b133456`](https://github.com/aufi/move-crane/commit/b133456).

### 2026-11-20

#### Vertex model smoke tests and setup record

- Recorded successful standalone GitHub Actions WIF and Vertex inference tests for Opus 5.5, Sonnet 4.6, and Haiku 4.5 in `migtools/crane`.
- Preserved run links, requested and served model IDs, and token counts in an archived setup guide. These tests establish repository-scoped authentication and model access; Fullsend runtime validation remains a separate step.
- Preserved the pre-deployment guide covering GitHub Apps, repository variables, agent triggers, activation checks, shutdown, and upgrades. Its earlier triage auto-code setting was superseded by the November 23 deployment.

Source: [archived Crane setup guide and smoke-test evidence](FULLSEND_CRANE_SETUP_RECORD_2026-11-20.md).

Recorded in commit [`b133456`](https://github.com/aufi/move-crane/commit/b133456) on November 23.

#### Pilot-to-upstream transfer analysis

- Compared the personal pilot with current upstream Crane, the installation PR, and all seven open pilot PRs.
- Recommended transferring shared cluster-free verification commands from pilot PR #7. Identified existing upstream PRs #1045 for the E2E skill and #1113 for ticket-guard.
- Identified the medium review finding threshold as a separate configuration choice. The November 23 deployment adopted it.
- Found that several pilot changes already existed upstream. Retained the `HasFilesRecursively` correction and CRD provenance reconciliation as separate product-change candidates.
- Ran the pilot's 22 Python tests and actionlint for ticket-guard successfully. The formatting check reported existing Go formatting differences. This analysis did not start agents, model requests, or live-cluster tests.

Source: [pilot transfer analysis](FULLSEND_PILOT_TRANSFER_ANALYSIS_2026-11-20.md).

Recorded in commit [`b133456`](https://github.com/aufi/move-crane/commit/b133456) on November 23.

#### Installation plan updated to v0.57.0

- Updated the Crane plan and related onboarding, identity, and cross-repository notes for Fullsend and fleet v0.57.0.
- Reviewed migration to the `pull_request` event shim, harness overrides, configuration compatibility, and Claude Code native subagent model selection.
- At this stage, the proposal selected Sonnet 5.5 for parents and native subagent tiers. The merged November 23 configuration later adopted upstream model selection.

Sources: [installation plan](FULLSEND_ENMAAS_PLAN.md), [GitHub identity guide](FULLSEND_MIGTOOLS_GITHUB_IDENTITY.md), [historical onboarding guide](FULLSEND_USER_ONBOARDING.md), [cross-repository plan](FULLSEND_CROSS_REPOSITORY_PILOT.md).

Recorded in commit [`9399a8f`](https://github.com/aufi/move-crane/commit/9399a8f).

### 2026-11-19

#### Repository-scoped WIF and first successful Vertex inference

- Recorded the merged ITPC inventory MR !9 adding `migtools` and `konveyor` to the central WIF provider's organization allowlist, along with its successful inventory pipeline.
- Added and read back a repository-scoped `roles/aiplatform.user` binding for `migtools/crane` in `mta-ops-fs-agents`.
- Recorded the merge of [Crane PR #1154](https://github.com/migtools/crane/pull/1154), which added a manual Vertex WIF smoke-test workflow.
- Verified the GitHub OIDC exchange. Investigated an initial Vertex permission failure and a subsequent Sonnet 4.6 HTTP 404. After Sonnet 5.5 was enabled in Model Garden, the smoke test passed authentication and inference.
- Selected all six standard agents and the managed mint at `https://mint.fullsend.sh`. Set and read back `FULLSEND_MINT_URL`; documented the five required GitHub Apps and the remaining need to confirm their access to Crane.
- Reworked the earlier EnMaaS plan for upstream `migtools/crane`, Claude Code, and Vertex WIF. The personal `aufi` repositories remained outside the ITPC allowlist.

Sources: [WIF allowlist and live validation record](FULLSEND_WIF_ALLOWLIST_MR.md), [GitHub identity setup](FULLSEND_MIGTOOLS_GITHUB_IDENTITY.md), [installation plan](FULLSEND_ENMAAS_PLAN.md).

Recorded in commits [`8b4062a`](https://github.com/aufi/move-crane/commit/8b4062a) and [`9a3c310`](https://github.com/aufi/move-crane/commit/9a3c310).

### 2026-11-18

#### Claude authentication options and initial GCP setup attempt

- Researched a return to Claude without storing an EnMaaS token on GitHub. Recommended GitHub Actions OIDC with Vertex WIF and the Claude Code runtime.
- Documented the differences between direct WIF, an OIDC inference gateway, GitHub App identity, and parent versus native subagent model selection.
- Verified that `mta-ops-fs-agents` was active, billing-enabled, and had the required APIs enabled.
- Attempted to create a WIF pool. The request failed because the current identity lacked `iam.workloadIdentityPools.create`; no WIF resource or GitHub setting changed in that attempt.
- A developer-authenticated Sonnet 4.6 request returned HTTP 404. Model access and the authentication route still needed resolution.

Source: [Claude WIF options and setup attempt](FULLSEND_CLAUDE_WIF_OPTIONS_2026-11-18.md).

Recorded in commit [`8b4062a`](https://github.com/aufi/move-crane/commit/8b4062a) on November 19.

### 2026-11-13

#### EnMaaS pilot deployment and agent validation

- Reviewed Fullsend and fleet v0.55.0, including migration from `create_issues` to `tracker.github.allowed_targets`, matching runtime and gateway versions, and explicit review-persona model overrides.
- Deployed EnMaaS through [pilot PR #16](https://github.com/aufi/crane-fullsend-pilot/pull/16), using pi and `rits/deepseek-ai/DeepSeek-V4.1-Flash-1017`. Initially enabled manual triage with auto-code off.
- Completed a live GitHub Actions triage smoke test. The agent used the selected model, returned a schema-valid result, and published its response on the issue.
- Enabled review, code, and fix through [pilot PR #18](https://github.com/aufi/crane-fullsend-pilot/pull/18). Verified review with seven executed personas, implementation of the `HasFilesRecursively` regression fix in [pilot PR #20](https://github.com/aufi/crane-fullsend-pilot/pull/20), and a manual fix that corrected the PR title and extended the tests.
- Recorded passing required CI after the fix. The implementation PR remained open for human review. These runs exercised cluster-free checks, not live Kubernetes E2E execution.
- Raised the review finding threshold to `medium` in runner and sandbox through [pilot PR #23](https://github.com/aufi/crane-fullsend-pilot/pull/23). Retro and prioritize remained disabled in this pilot.

Sources: [release and migration review](FULLSEND_UPDATES_2026-11-13.md), [deployment and triage validation](FULLSEND_ENMAAS_DEPLOYMENT_2026-11-13.md), [review, code, and fix validation](FULLSEND_ENMAAS_AGENT_VALIDATION_2026-11-13.md).

#### E2E assignment and labeling research

- Defined an E2E development sequence using existing PR CI, then runner-local minikube with validation feedback, followed by internal OpenShift or CRC execution. Implementation and live validation were still pending.
- Documented contextual and pipeline-managed labels, reserved-label behavior, skill overrides, triage promotion, and review risk settings. The labeling document itself made no configuration changes.

Sources: [E2E implementation assignment](FULLSEND_E2E_IMPLEMENTATION_ASSIGNMENT.md), [labeling guide](FULLSEND_LABELING.md).

Recorded in commits [`dbcbcf8`](https://github.com/aufi/move-crane/commit/dbcbcf8) and [`4bc90f8`](https://github.com/aufi/move-crane/commit/4bc90f8).

### 2026-11-10

#### DeepSeek selected for the EnMaaS plan

- Replaced GLM-5.3 with DeepSeek-V4.1-Flash-1017 as the primary model for the planned v0.54.0 upgrade. Retained GLM-5.3 as a comparison candidate.
- Replaced `FULLSEND_ENMAAS_GLM53_PLAN.md` with the model-independent filename `FULLSEND_ENMAAS_PLAN.md` and updated links in the runbook, onboarding, and cross-repository notes.
- Added requirements to verify reasoning state across tool calls, exact gateway model identity, streaming, and accounting. Connection details and deployment validation were still pending.

Sources: [plan at this revision](https://github.com/aufi/move-crane/blob/7d82d92/fullsend-ai/FULLSEND_ENMAAS_PLAN.md), [historical v0.44.0 runbook](FULLSEND_V0.44.0_RUNBOOK.md).

Recorded in commits [`7d82d92`](https://github.com/aufi/move-crane/commit/7d82d92) and [`5049fa0`](https://github.com/aufi/move-crane/commit/5049fa0).

### 2026-11-06

#### EnMaaS migration proposed after the sprint 211 pilot

- Added a v0.54.0 upgrade plan using EnMaaS and GLM-5.3, replacing the earlier OpenAI/Codex direction for the personal pilot.
- Preferred pi subject to API confirmation and identified gateway, authentication, model ID, connectivity, limits, and accounting as inputs still needed.
- Updated onboarding, the runbook, and cross-repository preparation to point to the new plan. A successful EnMaaS deployment was not yet recorded.

Source: [original GLM-5.3 plan in Git history](https://github.com/aufi/move-crane/blob/daab8af/fullsend-ai/FULLSEND_ENMAAS_GLM53_PLAN.md).

Recorded in commit [`daab8af`](https://github.com/aufi/move-crane/commit/daab8af).

### 2026-10-16

#### Cross-repository experiment documented

- Recorded `aufi/crane-lib-pilot` as an independent source copy of `migtools/crane-lib` at `926a5ffd044f510bb8175ed8ed4b07e052057b16`, with Issues enabled and Actions disabled.
- Designed a linked issue and PR sequence for a library change followed by a Crane dependency update. Fullsend was not installed in the library copy, and no agent work or tests had run there.
- Clarified that an issue-target allowlist does not grant GitHub access. Cross-repository issue creation also needs App access and a target-side FOREIGN grant; code changes need a separate run in the target repository.
- Documented the need for a reproducible dependency strategy before integration.

Source: [cross-repository pilot plan](FULLSEND_CROSS_REPOSITORY_PILOT.md).

Recorded in commits [`169a608`](https://github.com/aufi/move-crane/commit/169a608) and [`ba4fde3`](https://github.com/aufi/move-crane/commit/ba4fde3).

### 2026-10-13

#### Pilot preparation and contributor onboarding

- Added a developer and QE guide for requesting triage, review, code, and fix work and checking the resulting PRs.
- Updated the runbook to install triage, review, and coder roles together while retaining ordered validation. The role decision is dated October 12 in the document.
- Expanded local Podman and OpenShell instructions, authentication guidance, and post-merge readiness checks.

Sources: [historical user onboarding](FULLSEND_USER_ONBOARDING.md), [v0.44.0 runbook](FULLSEND_V0.44.0_RUNBOOK.md).

Recorded in commit [`7bdf237`](https://github.com/aufi/move-crane/commit/7bdf237).

### 2026-10-02

#### Runbook updated to Fullsend v0.44.0

- Replaced the v0.43.0 runbook with a v0.44.0 procedure for the dedicated Crane pilot.
- Selected Codex with OpenAI inference for that procedure and documented OpenShell 0.1.2, gateway schema v2, and explicit custom-provider credentials.
- Updated the organization evaluation and marked the original `move-crane` procedure as superseded. These changes describe the installation procedure, not a completed agent validation.

Sources: [v0.44.0 runbook](FULLSEND_V0.44.0_RUNBOOK.md), [migtools evaluation](FULLSEND_MIGTOOLS_EVALUATION.md), [superseded move-crane runbook](MOVE_CRANE_PILOT_RUNBOOK.md).

Recorded in commit [`675ba02`](https://github.com/aufi/move-crane/commit/675ba02).

### 2026-09-21

#### Dedicated Crane pilot repository prepared

- Moved the pilot target from the planning repository to `aufi/crane-fullsend-pilot`, an independent public content copy of Crane.
- Recorded repository creation, Issues activation, workflow pruning, `main` branch protection, required build/unit, lint, and PR-content checks, CODEOWNERS, and pilot instructions.
- Verified the merge gate with a throwaway PR and documented installation and rollback in a v0.43.0 runbook.

Sources: [original v0.43.0 runbook in Git history](https://github.com/aufi/move-crane/blob/03127a8/fullsend-ai/FULLSEND_V0.43.0_RUNBOOK.md), [preparation record retained in v0.44.0](FULLSEND_V0.44.0_RUNBOOK.md#preconditions-already-satisfied).

Recorded in commit [`03127a8`](https://github.com/aufi/move-crane/commit/03127a8).

### 2026-09-03

#### Fullsend adoption research started

- Added an evaluation of Fullsend for `migtools`, covering the per-repository operating model, GitHub App permissions, inference identity, metrics, and rollout decisions.
- Added a Fullsend v0.40.0 runbook for an initial manual, triage-only pilot in `aufi/move-crane`, with local smoke-test, installation, validation, and rollback steps.
- Proposed a limited pilot before broader adoption. The later dedicated Crane pilot superseded this target.

Sources: [migtools evaluation](FULLSEND_MIGTOOLS_EVALUATION.md), [original move-crane pilot runbook](MOVE_CRANE_PILOT_RUNBOOK.md).

Recorded in commit [`b7d470f`](https://github.com/aufi/move-crane/commit/b7d470f).

### Maintaining this log

Add new dated entries above the existing ones. Record what changed, the observed result, and links to the supporting documents, PRs, or runs. Keep proposed work distinct from completed deployment and validation. When an older document is revised, use a pinned Git link where its earlier contents matter to the entry.
