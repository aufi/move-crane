# Fullsend and onboarding migtools/crane

Draft for a twenty-minute presentation in English. Status reflects the configuration and documentation checked on November 24, 2026.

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
| 9 | What the pilot demonstrated | 2:00 | 12:30 to 14:30 |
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

`migtools/crane`: deployed through [PR #1155](https://github.com/migtools/crane/pull/1155), merged on November 23, 2026.

### Speaker notes

Crane has routine development tasks that require repeatedly reading context, preparing a change, and checking the result. We want to find out where an agent can save us work. Reviewing a smaller PR or fixing a bug with a clear regression test is a typical starting point.

Fullsend is an open-source project for development workflow automation. In Crane, we use it as development infrastructure. Users of the migration CLI do not need it, and installing it does not change the Kubernetes application migration workflow.

Today we will cover two parts of onboarding. First, connecting the repository, identities, and models. Then, everyday use for developers and QE engineers. At the end, we will distinguish the documented pilot results from the status of the new upstream installation.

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

All six agents are enabled in Crane. Prioritize runs only on request.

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
Agent in a sandbox, Claude Code runtime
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

We currently use Fullsend and fleet agents v0.57.0, the Claude Code runtime, and the Vertex `global` endpoint. Parent agents select Opus 5.5. Upstream configuration uses Sonnet 4.6 for native Sonnet personas, and the documented native Haiku default is Haiku 4.5. We checked model availability through standalone smoke tests.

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

The versioned configuration reached `main` through PR #1155. Agent sources reference upstream directly, are pinned to a commit, and include SHA-256 integrity checks. Standalone smoke tests confirmed WIF and model access. The next step is validating the complete Fullsend execution path in the upstream repository.

---

## 5. How we configured agent behavior

### On the slide

- Triage does not start implementation automatically. A human requests it with `/fs-code` or `ready-to-code`.
- Review publishes findings at `medium` severity and above.
- Positive verdicts are temporarily published as comments with `requires-manual-review`. The bot does not issue `APPROVED` reviews.
- Review can issue `REQUEST_CHANGES`.
- Automatic merging is disabled.
- Prioritize runs only on request.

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

Same-repository PRs can receive automatic review when opened, updated, or marked ready for review. Fork and Dependabot PRs do not receive automatic review or retro. An authorized user can request a review of a fork PR with `/fs-review`.

For QE tasks, specify the scenario to verify and the available environment. A request to add an E2E test does not establish that the agent can run a live cluster test.

---

## 7. Writing a task for the code agent

### On the slide

Describe a specific defect, expected behavior, and a verifiable outcome.

```text
Title: HasFilesRecursively reports a directory as empty for marker-like filenames

Observed behavior:
A directory containing a file whose name includes "(no files)"
can be reported as empty.

Expected behavior:
Determine whether files exist from the discovered entries,
independently of the human-readable listing.

Scope:
HasFilesRecursively in e2e-tests/utils/utils.go and its unit tests.

Acceptance criteria:
The regression test fails before the fix and passes after it.
Cover an ordinary file, an empty directory, and a missing path.
No cluster is required. Avoid unrelated formatting changes.
```

Start implementation with a separate `/fs-code` comment.

### Speaker notes

This example is based on a real defect used in the pilot. The text shown is a shortened illustration of the task, rather than a verbatim copy of the original issue.

The task defines both the problem and how to verify the result. The agent knows it should fix file-presence detection without deriving the result from a human-readable string. It also has a bounded scope and specific test cases.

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
/fs-fix Add a regression test for a nested empty directory and address the failing PR title check.
```

To stop automatic fixes for one PR, post `/fs-fix-stop` as a standalone comment.

### Speaker notes

Each step has a visible output. For code, expect a branch and PR. For review, expect specific findings. For fix, inspect the new commit, any PR metadata changes, and the updated CI results.

Include the essential context directly in `/fs-fix`. Do not assume the agent will correctly infer priorities from every earlier discussion. An instruction that names the failure and expected result is easiest to verify.

Eligible Fullsend PRs can receive automatic fixes after review. Human-authored PRs can opt in with the `fullsend-fix` label. The `/fs-fix-stop` command adds `fullsend-no-fix` and stops automatic fixes for that PR. The PR author or a user with write permission can use it. A subsequent `/fs-fix` re-engages the agent.

---

## 9. What the pilot demonstrated

### On the slide

Personal pilot in `aufi/crane-fullsend-pilot`, November 13, 2026.

| Step | Documented result |
| --- | --- |
| Review of an existing PR | Seven review personas executed and the result was published |
| Code for the `HasFilesRecursively` defect | New PR #20; the regression failed before the fix and passed afterward |
| Fix for PR #20 | Corrected title, additional tests, and all required CI checks passing |

- The code agent initially produced a title that failed the convention check.
- The pilot used Fullsend v0.55.0, the pi runtime, and DeepSeek through EnMaaS.
- These results do not validate the new upstream installation with Claude and Vertex AI.

### Speaker notes

The pilot exercised a real lifecycle through GitHub Actions. The code task involved a defect where a filename containing `(no files)` could affect empty-directory detection. The agent separated file-presence detection from the text listing and added a regression test. The record includes a failure on the original implementation and a pass after the fix.

Creating the initial PR did not mean all CI checks passed. The title did not meet the required convention. A subsequent manual `/fs-fix` had the agent inspect the failure, correct the title, and extend the tests. After that update, the required build and unit tests, lint, and PR-content checks passed. At the time of the validation record, the PR remained open for human review.

We also encountered practical limitations. Some commands invoked through `make` could not run in the sandbox, so the agent used the underlying commands. Validation covered cluster-free tests and E2E package compilation. No live Kubernetes scenario ran.

The bot also published an approval in the earlier pilot. The current Crane configuration converts positive verdicts to comments. The pilot gave us experience with the process, rather than proof of the quality of every future change or a cost measurement for the new backend.

---

## 10. Short GitHub demo

### On the slide

Using [pilot PR #20](https://github.com/aufi/crane-fullsend-pilot/pull/20), show:

1. The original [issue #19](https://github.com/aufi/crane-fullsend-pilot/issues/19) and implementation request.
2. The fix diff and regression test.
3. The follow-up fix and CI results.

Then open the upstream Crane [user guide](https://github.com/migtools/crane/blob/main/docs/development/fullsend.md) for current commands and permissions.

### Speaker notes

The demo should show where to find the task, the change, and evidence of validation. Spend about 20 seconds on the issue. Show the fix and test in the PR for about 35 seconds. Use another 20 seconds for the title correction and CI results. Spend the final 15 seconds opening the upstream guide.

A live run can take longer than the demo slot. Use completed runs opened in advance or screenshots. If upstream validation has been completed by the presentation date, you can replace this demo with its issue and PR. Update the following status slide first.

---

## 11. What is deployed and what still needs validation

### On the slide

Status according to documentation checked on November 24, 2026.

| Area | Status |
| --- | --- |
| Configuration and workflows in `migtools/crane/main` | Deployed |
| GitHub OIDC, ITPC WIF, and access to selected Vertex models | Standalone smoke tests passed |
| Fullsend GitHub App token minting in upstream Crane | Not yet verified |
| End-to-end agent execution and native subagent model selection | Not yet verified |
| Credential refresh during long-running sessions | Not yet verified |

The next step is an actual upstream agent run with a verified published result.

### Speaker notes

The merged installation PR confirms configuration deployment. A standalone model smoke test confirms cloud identity and model inference. To establish a working agent lifecycle, we also need evidence of token minting, agent execution, and publication of the result to GitHub.

Even a successful Actions run does not necessarily prove an agent performed work. A workflow can evaluate routing without starting any agent. During validation, look for the specific agent job, its execution, and the corresponding comment, review, or PR. For longer sessions, verify credential refresh separately.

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

- Before presenting, recheck the upstream [installation status](https://github.com/migtools/crane/blob/main/docs/development/fullsend_setup.md#current-status). If agent runs have been completed, update slide 11 based on documented results.
- Open pilot issue #19, PR #20, its diff, and the follow-up CI results. Identify the different runtime and backend when presenting pilot results.
- Prepare screenshots of the task, diff, and CI results in case GitHub is unavailable.
- Commands in the presentation are examples. If you intend to launch an upstream agent during the talk, select a suitable issue or PR and check your permissions beforehand. Do not wait for the run to finish during the demo slot.
- If you need to shorten the talk, keep the command table and validation status. Reduce technical detail about identities and models.

## Appendix B. Sources

### Current upstream configuration and guides

- [Fullsend upstream](https://github.com/fullsend-ai/fullsend)
- [Crane user guide](https://github.com/migtools/crane/blob/main/docs/development/fullsend.md)
- [Crane setup and operations](https://github.com/migtools/crane/blob/main/docs/development/fullsend_setup.md)
- [Vertex WIF smoke test](https://github.com/migtools/crane/blob/main/docs/development/vertex-wif-smoke-test.md)
- [Installation PR #1155](https://github.com/migtools/crane/pull/1155)
- [Configuration at deployment](https://github.com/migtools/crane/blob/bc4cf4f33e79fd86c20fab1e297e21ad6798c344/.fullsend/config.yaml)

### Deployment and pilot records

- [Upstream deployment record, November 23](FULLSEND_CRANE_DEPLOYMENT_2026-11-23.md)
- [Smoke tests and earlier setup record, November 20](FULLSEND_CRANE_SETUP_RECORD_2026-11-20.md)
- [Pilot review, code, and fix validation, November 13](FULLSEND_ENMAAS_AGENT_VALIDATION_2026-11-13.md)
- [Pilot review run](https://github.com/aufi/crane-fullsend-pilot/actions/runs/43447504422)
- [Pilot code run](https://github.com/aufi/crane-fullsend-pilot/actions/runs/43448317571)
- [Pilot fix run](https://github.com/aufi/crane-fullsend-pilot/actions/runs/43452131447)
- [Research, pilot, and deployment timeline](README.md)
