# Fullsend and onboarding migtools/crane

Draft for a twenty-minute presentation in English. Configuration is from [`migtools/crane` at `8679e68`](https://github.com/migtools/crane/blob/8679e684d130b1d17c1a1b8e6ec91d1272523149/.fullsend/config.yaml). Execution evidence comes from upstream PRs and Actions runs checked on November 30, 2026.

- The audience is Crane developers, QE engineers, and maintainers. Familiarity with GitHub issues, pull requests, and CI is assumed.
- The goal is to explain what Fullsend does, how we onboarded `migtools/crane`, and how to request a first task.
- The talk, including a short demo, takes 18 minutes. The final 2 minutes are for questions.
- Each numbered section corresponds to one future slide. "On the slide" contains the visible content; speaker notes support the presenter.
- References and demo preparation at the end are appendices outside the time limit.

## Timing

| Slide | Topic | Duration | Presentation time |
| --- | --- | --- | --- |
| 1 | Why Fullsend in Crane | 1:00 | 0:00 to 1:00 |
| 2 | What the agents do | 1:30 | 1:00 to 2:30 |
| 3 | How a request runs | 1:30 | 2:30 to 4:00 |
| 4 | What repository onboarding involved | 2:00 | 4:00 to 6:00 |
| 5 | How we configured agent behavior | 1:30 | 6:00 to 7:30 |
| 6 | Getting started as a developer or QE engineer | 1:30 | 7:30 to 9:00 |
| 7 | Writing a task for the code agent | 2:00 | 9:00 to 11:00 |
| 8 | From an issue to an updated PR | 1:30 | 11:00 to 12:30 |
| 9 | What ran in upstream Crane | 2:00 | 12:30 to 14:30 |
| 10 | Short GitHub demo | 1:30 | 14:30 to 16:00 |
| 11 | What is deployed and what still needs validation | 1:00 | 16:00 to 17:00 |
| 12 | First use within the team | 1:00 | 17:00 to 18:00 |
| 13 | Questions | 2:00 | 18:00 to 20:00 |

---

## 1. Why Fullsend in Crane

### On the slide

**Fullsend brings AI agents into issue and pull request workflows.**

- Request work directly in GitHub.
- An agent can triage an issue, review code, implement a task, or update a PR.
- Assess the result through the diff, tests, CI, and human review.

Crane enabled Fullsend on November 23 in [#1155](https://github.com/migtools/crane/pull/1155) and upgraded to v0.57.1 on November 25 in [#1159](https://github.com/migtools/crane/pull/1159).

### Speaker notes

Crane has routine development tasks that require repeatedly reading context, preparing a change, and checking the result. We want to find out where an agent can save us work. Reviewing a smaller PR or fixing a bug with a clear regression test is a typical starting point.

Fullsend is an open-source project for development workflow automation. In Crane, we use it as development infrastructure. Users of the migration CLI do not need it, and installing it does not change the Kubernetes application migration workflow.

First we'll cover what the maintainers connected. Then we'll look at what a contributor actually does. On one merged Crane PR, a reviewer spotted that the tutorial showed the wrong export output. We'll follow the human's fix requests and see who approved the result.

---

## 2. What the agents do

### On the slide

| Agent | Input | Output |
| --- | --- | --- |
| Triage | Issue | Assessment, clarification questions, and labels |
| Code | Well-defined issue | Implementation in a new branch and PR |
| Review | PR | Review findings |
| Fix | PR and a specific instruction | PR updates |
| Retro | Completed issue or PR | Analysis of the work and suggested improvements |
| Prioritize | Issue | RICE scores and reasoning in a comment |

All six agents are enabled in Crane. Retro and prioritize run only on request.

### Speaker notes

For initial use, the most relevant agents are triage, review, code, and fix. Triage helps determine whether an issue contains enough information. Code takes the task described in an issue and prepares a PR. Review reads the proposed change and publishes findings. Fix updates a PR in response to a specific instruction or an eligible review event.

Review can delegate individual checks to specialized personas. These focus on areas such as correctness, security, and alignment with the original intent. Users do not need to launch them individually.

Retro looks back at completed work. Prioritize estimates Reach, Impact, Confidence, and Effort. In our installation, it posts the result as a comment. We have not selected a Projects board for automatic updates.

---

## 3. How a request runs

### On the slide

```text
Issue / PR / command in a comment
                 |
                 v
GitHub Actions + authorization + repository configuration
                 |
                 v
Agent in a sandbox, using Claude Code or pi
       |                              |
       v                              v
GitHub App token                 Vertex AI through WIF
Comments, reviews, branches, PRs  Model inference
                 |
                 v
Result in GitHub and execution record in Actions
```

Using Fullsend through GitHub requires no local installation or personal model key.

### Speaker notes

A GitHub event triggers a workflow. Fullsend evaluates agent routing and the user's permissions. Repository configuration lives in `.fullsend/config.yaml`, and the entry workflow is `.github/workflows/fullsend.yaml`.

There are two separate identities. To work with GitHub, the agent obtains a short-lived GitHub App token from `mint.fullsend.sh`. To call the model, it uses GitHub Actions OIDC and Workload Identity Federation, or WIF. This path provides access to Vertex AI in the designated GCP project. The mint does not provide model inference.

Crane pins Fullsend and its agents to v0.57.1 and uses the Vertex `global` endpoint. With Claude Code, triage, fix, and retro select Sonnet 4.6; code uses the `opus` alias (Opus 5.5, with an Opus 4.6 fallback if the model is not served). With pi, review selects Sonnet 4.6 and prioritize selects Gemini 3.8 Flash. A review can delegate to other models. Slide 11 shows which assignments we have actually seen run.

---

## 4. What repository onboarding involved

### On the slide

| Area | What `migtools/crane` needed |
| --- | --- |
| GitHub identity | Five GitHub Apps with repository access; code and fix share the coder App |
| Models and cloud | ITPC WIF, repository-scoped IAM access, and enabled Vertex AI models |
| Actions settings | Variables for the mint, GCP project, and WIF provider |
| Versioned configuration | Workflows, six agents, commit pins, and integrity hashes |
| Validation | WIF and model smoke tests, lint, followed by actual agent runs |

The installation is in upstream `migtools/crane`. A separate personal pilot preceded it.

### Speaker notes

Connecting the repository required work in both GitHub and GCP. We use five Apps for all six agents because code and fix share `fullsend-ai-coder`. Their access to the specific repository must be configured, and token issuance through the mint must be verified.

For inference, we used the central ITPC WIF provider. The organization had to be included in its allowlist. In the inference project, `mta-ops-fs-agents`, we configured `roles/aiplatform.user` for the `migtools/crane` identity. Enabling the required models in Model Garden was a separate step. A successful OIDC token exchange alone does not confirm model availability.

The workflows read `VERTEX_PROJECT_ID` and `VERTEX_WIF_PROVIDER` from repository variables. This path requires no stored service-account private key or model API key. Cloud access and a person's permission to invoke an agent are separate concerns.

PR #1155 added the initial configuration to `main`. PR #1159 updated the workflow and agent commit pins, SHA-256 hashes, model assignments, and retro trigger. The GitHub Apps and WIF provider stayed the same. The first installation already produced an upstream code PR; later runs show what worked after the model changes.

---

## 5. How we configured agent behavior

### On the slide

- Triage does not start implementation automatically. A human requests it with `/fs-code` or `ready-to-code`.
- Review publishes findings at `medium` severity and above.
- Positive verdicts are temporarily published as comments with `requires-manual-review`. The bot does not issue `APPROVED` reviews.
- Review can issue `REQUEST_CHANGES`.
- Automatic merging is disabled.
- Retro and prioritize run only on request. Merging a PR does not start retro.

### Speaker notes

These settings describe the current Crane installation. They may differ from upstream defaults or older pilot records.

We disabled automatic promotion from triage to implementation. Triage can prepare context and identify missing information, but an authorized human starts the implementation step.

For review, we set the publication threshold to medium to avoid filling PRs with minor style suggestions. This is separate from temporarily withholding positive approvals. The agent publishes a positive verdict as a comment and requires human review. A negative verdict can still produce `REQUEST_CHANGES`.

Some events still trigger agents automatically. Examples include reviews of same-repository PRs and eligible fixes following review. The installation as a whole therefore does not run exclusively on manual commands.

---

## 6. Getting started as a developer or QE engineer

### On the slide

Put the command at the beginning of a new issue or PR comment.

| Command | Where | Minimum repository permission |
| --- | --- | --- |
| `/fs-triage` | Issue | Triage |
| `/fs-review` | PR | Triage |
| `/fs-code` | Issue | Write |
| `/fs-fix <specific instruction>` | PR | Write |
| `/fs-retro` | Completed issue or PR | Write |
| `/fs-prioritize` | Issue | Write |

Effective GitHub permissions count, including team access. An entry in `OWNERS` alone does not grant access.

### Speaker notes

To get started, you need an existing issue or PR and the appropriate GitHub role. There is no need to install a CLI, sign in to Vertex, or copy a token into your local environment.

Post the command in a new comment, rather than only in the issue description or a quotation. Then follow the agent's status comment and GitHub Actions link. If nothing happens, first check the target type, command syntax, and user permissions.

Same-repository PRs can receive automatic review when opened, updated, or marked ready for review. Fork and Dependabot PRs do not receive automatic review. An authorized user can request a review of a fork PR with `/fs-review`.

For QE tasks, specify the scenario to verify and the available environment. A request to add an E2E test does not establish that the agent can run a live cluster test.

---

## 7. Writing a task for the code agent

### On the slide

Describe a specific defect, expected behavior, and a verifiable outcome.

```text
Title: Catch file paths that break go install before a Crane release

Problem: A colon in a golden manifest filename prevented Go from
building the module zip. The files were renamed, but it can happen again.

Acceptance criteria: A unit test checks the module tree using Go's module
zip rules and names each invalid path. Show that a valid filename passes
and a filename containing a colon fails. No Kubernetes cluster is needed.
```

Start implementation with a separate `/fs-code` comment.

### Speaker notes

This is a teaching example based on upstream [issue #822](https://github.com/migtools/crane/issues/822) and the resulting [PR #1158](https://github.com/migtools/crane/pull/1158). The actual [human request](https://github.com/migtools/crane/issues/822#issuecomment-7106246568) was short: `/fs-code add unit test`. The issue already supplied context.

The original packaging defect had already been fixed. The requested change was a regression test. The agent added a root-package test using `golang.org/x/mod/zip.CheckDir`, which checks the same path rules Go uses to build the archive. That distinction kept the change small enough to review.

When requesting work in Crane, include a concrete command, input manifest, or error message. If the platform matters, add the source and target cluster details or API version. For tests, state whether they should run without a cluster, compile only, or verify a migration on an available cluster.

A request such as "fix the E2E tests" leaves the expected behavior and completion criteria unclear. Before starting the code agent, establish what the PR should demonstrate. If that is still unclear, begin with an issue discussion or triage.

---

## 8. From an issue to an updated PR

### On the slide

```text
Issue with acceptance criteria
  → optionally request /fs-triage and clarify the task
  → a human requests /fs-code
  → the agent opens a PR
  → CI + /fs-review + human review
  → request a specific /fs-fix based on the results
  → inspect the new diff and CI
  → merge under repository rules
```

Example fix request:

```text
/fs-fix Make the export tutorial use demo-app to match NAMESPACE and show the phase labels printed by the CLI.
```

To stop automatic fixes for one PR, post `/fs-fix-stop` as a standalone comment.

### Speaker notes

Each step has a visible output. For code, expect a branch and PR. For review, expect specific findings. For fix, inspect the new commit, any PR metadata changes, and the updated CI results.

Include the essential context directly in `/fs-fix`. Do not assume the agent will correctly infer priorities from every earlier discussion. An instruction that names the failure and expected result is easiest to verify.

Eligible Fullsend PRs can receive automatic fixes after review. Human-authored PRs can opt in with the `fullsend-fix` label. The `/fs-fix-stop` command adds `fullsend-no-fix` and stops automatic fixes for that PR. The PR author or a user with write permission can use it. A subsequent `/fs-fix` re-engages the agent.

---

## 9. What ran in upstream Crane

### On the slide

| Request in `migtools/crane` | What the team could inspect |
| --- | --- |
| Add a regression test to [#822](https://github.com/migtools/crane/issues/822) | The v0.57.0 code agent opened [#1158](https://github.com/migtools/crane/pull/1158). The test is now on `main`. |
| Triage [#269](https://github.com/migtools/crane/issues/269#issuecomment-7257067179) | On November 29 the Sonnet 4.6 agent pointed to existing CLI code that already implemented the requested behavior. |
| Review export documentation on [#1173](https://github.com/migtools/crane/pull/1173) | The pi review found two discrepancies. A contributor requested two fixes, and a human approved the updated PR before merge. |

### Speaker notes

These are three different outcomes. The code agent wrote a test. The triage agent found that the team could avoid a duplicate implementation. On the documentation PR, Fullsend reviewed and edited a change that GitHub Actions had originally opened.

On #1173 the new export guide used informal names for the five phases, and the tutorial still showed the old output. The first fix corrected the phase names and replaced the example. A contributor noticed that the example still used the wrong namespace and did not match the CLI counters. The second fix addressed those details. The [final review](https://github.com/migtools/crane/pull/1173#issuecomment-7261927782) records both findings as resolved and calls for human sign-off. The PR merged on November 30.

---

## 10. Short GitHub demo

### On the slide

Open [upstream PR #1173](https://github.com/migtools/crane/pull/1173). Follow one discrepancy: the tutorial sets `NAMESPACE=demo-app`, but its example output used `my-app`.

1. Show the [contributor's exact `/fs-fix` request](https://github.com/migtools/crane/pull/1173#issuecomment-7264559421).
2. Open the [resulting commit](https://github.com/migtools/crane/pull/1173/commits/1bea390832b582122bf3dfccea308f43551ff604) and find the corrected namespace and phase counters.
3. Show the [final review](https://github.com/migtools/crane/pull/1173#issuecomment-7261927782), then the human approval and merge in the PR timeline.

### Speaker notes

Spend 20 seconds on the instruction, 35 on the diff, and 35 on the final review and human approval. Open the tabs beforehand. If someone asks how to tell that an agent actually ran, the [fix status comment](https://github.com/migtools/crane/pull/1173#issuecomment-7264578427) names Claude Code and Sonnet 4.6 and links to the job that produced the change.

---

## 11. What is deployed and what still needs validation

### On the slide

Upstream evidence as of November 30, 2026:

| Area | Status |
| --- | --- |
| Installation and access | v0.57.1 deployed; standalone Claude inference through WIF passed. Earlier v0.57.0 runs verified GitHub App token minting and published triage, code, and review results. |
| After the upgrade | [Triage](https://github.com/migtools/crane/issues/269#issuecomment-7257024391), [pi review](https://github.com/migtools/crane/pull/1173#issuecomment-7261740497), and [Claude Code fix](https://github.com/migtools/crane/pull/1173#issuecomment-7264101353) completed and posted to GitHub. |
| Mixed-model review | The [review run](https://github.com/migtools/crane/actions/runs/46303706131) recorded a Sonnet 4.6 parent and six successful child runs: four Gemini 3.8 Flash, two Opus 5.5. |
| Still to demonstrate | The v0.57.1 prioritize and retro routes, and credential refresh during a long session. |

### Speaker notes

The [setup guide](https://github.com/migtools/crane/blob/8679e684d130b1d17c1a1b8e6ec91d1272523149/docs/development/fullsend_setup.md#current-status) still lists mixed-model review as pending. The newer `fullsend-review` artifact on the linked run contains `review-subagents-usage.jsonl`. It records nonzero usage and `isError: false` for Gemini on docs, intent, risk, and style, and for Opus on correctness and challenger. That establishes Gemini access through pi review, not a completed prioritize run. Likewise, [the retro on #1161](https://github.com/migtools/crane/pull/1161#issuecomment-7156497903) predates the switch to request-only Sonnet retro.

For validation, pair a named agent job with its published output. For comparison, [this successful workflow](https://github.com/migtools/crane/actions/runs/46323170999) only routed an event: all agent jobs were skipped.

---

## 12. First use within the team

### On the slide

- Choose a small issue with reproduction steps and a testable outcome, or an existing smaller PR.
- Check your GitHub permissions and use `/fs-triage`, `/fs-review`, or `/fs-code`.
- Follow the linked Actions run, diff, and test results.
- Assess the findings and the usefulness of the change during human review.
- If something fails, share the run URL and failing step with a maintainer.

Guide: [`docs/development/fullsend.md`](https://github.com/migtools/crane/blob/main/docs/development/fullsend.md)

### Speaker notes

The first result we want is a useful contribution to a real task with a traceable execution record. For review, we will track confirmed findings and false positives. For implementation, we care about correctness, test quality, and the amount of manual correction. We also need runtime and consumption data before claiming time or cost savings.

If automatic fixes on one PR are heading in the wrong direction, use `/fs-fix-stop`. The operations guide also describes stopping dispatch across the installation with `kill_switch`. For everyday use, remember where to post a command and where to check the actual result.

---

## 13. Questions

### On the slide

Which specific Crane task should we try first?

- A small bug with a regression test?
- Review of an existing PR?
- Additional tests for precisely described behavior?

### Speaker notes

Leave two minutes for questions. If discussion does not start, return to a specific backlog issue and discuss what it needs before assigning it to the code agent. Choosing a first task helps put the presentation into practice within the team.

---

## Appendix A. Presenter preparation

This section is not shown on slides.

- Before presenting, compare the upstream [installation status](https://github.com/migtools/crane/blob/main/docs/development/fullsend_setup.md#current-status) with recent agent jobs and published results. Update slide 11 if new evidence changes it.
- Open PR #1173 at the second fix request, its commit, and the final review. Keep screenshots of these three views in case GitHub is unavailable.
- Commands in the presentation are examples. If you intend to launch an upstream agent during the talk, select a suitable issue or PR and check your permissions beforehand. Do not wait for the run to finish during the demo slot.
- If you need to shorten the talk, keep the command table and validation status. Reduce technical detail about identities and models.

## Appendix B. Sources

### Current upstream configuration and guides

- [Fullsend upstream](https://github.com/fullsend-ai/fullsend)
- [Crane user guide](https://github.com/migtools/crane/blob/main/docs/development/fullsend.md)
- [Crane setup and operations](https://github.com/migtools/crane/blob/main/docs/development/fullsend_setup.md)
- [Vertex WIF smoke test](https://github.com/migtools/crane/blob/main/docs/development/vertex-wif-smoke-test.md)
- [Installation PR #1155](https://github.com/migtools/crane/pull/1155)
- [Upgrade and model routing PR #1159](https://github.com/migtools/crane/pull/1159)
- [v0.57.1 configuration checked for this talk](https://github.com/migtools/crane/blob/8679e684d130b1d17c1a1b8e6ec91d1272523149/.fullsend/config.yaml)
- [Configuration at deployment](https://github.com/migtools/crane/blob/bc4cf4f33e79fd86c20fab1e297e21ad6798c344/.fullsend/config.yaml)

### Deployment and pilot records

- [Upstream deployment record, November 23](FULLSEND_CRANE_DEPLOYMENT_2026-11-23.md)
- [Smoke tests and earlier setup record, November 20](FULLSEND_CRANE_SETUP_RECORD_2026-11-20.md)
- [Pilot review, code, and fix validation, November 13](FULLSEND_ENMAAS_AGENT_VALIDATION_2026-11-13.md)
- [Pilot review run](https://github.com/aufi/crane-fullsend-pilot/actions/runs/43447504422)
- [Pilot code run](https://github.com/aufi/crane-fullsend-pilot/actions/runs/43448317571)
- [Pilot fix run](https://github.com/aufi/crane-fullsend-pilot/actions/runs/43452131447)
- [Research, pilot, and deployment timeline](README.md)
