# How we onboarded migtools/crane to Fullsend

15-minute talk, followed by 5 minutes of questions. Evidence snapshot: November 30, 2026. Audience: engineers familiar with GitHub who may be new to either project.

| Part | Time | Slides |
| --- | --- | --- |
| 1. What Fullsend is and where it runs | 0:00–2:30 | 1 |
| 2. The repository we connected | 2:30–3:00 | 2 |
| 3. Onboarding: pilot, identities, and repository changes | 3:00–10:00 | 3–5 |
| 4. Deployment and a short repository demo | 10:00–14:00 | 6–7 |
| 5. Takeaways and links | 14:00–15:00 | 8 |
| Questions after the talk | 15:00–20:00 | Leave slide 8 on screen |

## 1. Fullsend runs agents on GitHub issues and PRs

**0:00–2:30 · What Fullsend is**

In Crane, the request starts in GitHub and the result comes back to the same issue or pull request.

| | |
| --- | --- |
| Trigger | A GitHub event or a command such as `/fs-review` starts a workflow. |
| Execution | GitHub Actions checks permissions and dispatches the selected role. The agent runs in an isolated sandbox using Claude Code or pi. |
| Model | The runtime calls a model on Vertex AI. A review can delegate checks to more than one model. |
| Result | A GitHub App publishes a comment, review, or code change. Actions keeps the execution record. |

**Speaker notes**

Start with a contributor who already has a PR open. They post `/fs-review` as a new comment. There is no local Fullsend installation and they do not supply their own model key. The observable result is a review attached to the change they asked about.

Fullsend provides the workflow and agent definitions; the enrolled repository selects its agents and triggers. Crane enables six roles. Triage asks what is missing from an issue. Code opens a PR. Review examines a diff and fix can update it. Retro looks back at completed work, and prioritize scores an issue on request. These roles have different permissions. A reviewer can comment without needing the coder's permission to push commits.

Keep three locations distinct when explaining the diagram in words: GitHub receives the request, the runner hosts the sandbox, and Vertex serves the model. The Kubernetes clusters that Crane migrates are not where Fullsend runs.

## 2. Crane is the migration CLI

**2:30–3:00 · Where we integrated it**

[migtools/crane](https://github.com/migtools/crane) helps application owners migrate Kubernetes workloads and persistent data between clusters.

| | |
| --- | --- |
| CLI users | Export resources, transform manifests, and transfer persistent data. |
| Contributors | Develop and review the Go CLI, its tests, and its documentation in GitHub. This is where Fullsend fits. |

**Speaker notes**

Someone migrating an application with Crane does not need Fullsend. We connected the development repository so that its contributors could ask for help on an issue or a PR. The distinction matters later: a test that needs a Kubernetes cluster does not gain one just because an agent is working on the repository.

## 3. Start in a separate pilot repository

**3:00–5:00 · Onboarding / pilot**

We used a standalone copy of Crane to test the full issue-to-PR workflow before enabling it upstream.

| | |
| --- | --- |
| Set the boundary | Protect `main`, keep build, lint and PR checks, and start with manual triage. |
| Exercise a real task | In the pilot, pi called DeepSeek through EnMaaS. [Issue #19](https://github.com/aufi/crane-fullsend-pilot/issues/19) reproduced an empty-directory detection bug. |
| Inspect the result | The code agent opened [PR #20](https://github.com/aufi/crane-fullsend-pilot/pull/20). The regression failed before the fix and passed after it. A follow-up fixed the PR title and extended the tests. |

**Speaker notes**

The pilot was an independent repository with Crane history, not a GitHub fork. That let us try issue events, App permissions, branch rules, and Actions together without sending experimental changes to upstream Crane. We started by asking triage to post a result, then enabled review, code, and fix.

The bug makes a useful acceptance test: a real file with `(no files)` in its name fooled a helper that read a human-readable directory listing. The agent had to produce a failing regression test, then fix the helper. Creating a PR was only part of the exercise: its title failed a repository check, so we also got to see whether the fix agent could act on feedback. No live Kubernetes cluster was necessary. This validated the workflow on the pilot backend; upstream model access still needed a separate test.

## 4. Give the job two different identities

**5:00–7:30 · Onboarding / access**

Permission to comment on a PR and permission to call a model come from different systems.

| | |
| --- | --- |
| GitHub access | Grant five Fullsend GitHub Apps access to `crane`. Code and fix share the coder App. The managed mint issues short-lived installation tokens. |
| Model access | Allow `migtools` at the ITPC Workload Identity Federation (WIF) provider. Grant the `migtools/crane` identity `roles/aiplatform.user` in the inference project. Enable the models in Vertex Model Garden. |
| Test separately | [PR #1154](https://github.com/migtools/crane/pull/1154) added a smoke test: first exchange the Actions OIDC token; then request inference and check the returned model ID. |

**Speaker notes**

The GitHub administrator chooses which repositories the Apps can access. The managed mint supplies a short-lived token for the selected App. This is how the review agent can post as itself and the coder can push to a PR branch. The contributor's own GitHub role separately determines which commands they can request.

For inference, the job presents a GitHub OIDC identity to the central WIF provider. Allowing the organization through that provider did not give every repository access to the cloud project. The project administrator bound the Vertex role to `migtools/crane` specifically. Actions variables identify the project and provider; this route needs no stored service-account key or model API key.

The first authentication-only test passed, but inference returned 403. After the IAM change, a model request returned 404. Enabling Sonnet 5.5 in Model Garden produced a successful inference response. These were different failure points: token exchange, project permission, and model availability. None of them tested whether a GitHub App could publish a review.

## 5. Make the repository predictable for agents

**7:30–10:00 · Onboarding / repository changes**

The installation defines when an agent can act. Repository instructions tell it how to check its work.

| | |
| --- | --- |
| Version the setup | `.github/workflows/fullsend.yaml` dispatches events. `.fullsend/config.yaml` selects roles, triggers, and models. Pin workflow and agent sources; check agent content hashes. |
| Define review policy | Triage does not start implementation. Review publishes medium-or-higher findings; a positive verdict still needs human review. Automatic merge is off. |
| Give a test recipe | The pilot documented `make test-unit` and `make test-e2e-compile`. Explain in `AGENTS.md` which checks need a cluster and which can run in the sandbox. |

**Speaker notes**

Crane's workflows pass the repository variables `VERTEX_PROJECT_ID` and `VERTEX_WIF_PROVIDER` to the reusable workflow. Keep the agent source pins in reviewable configuration. Run Fullsend lint to resolve the sources and actionlint on the workflows before merging. Repo-specific workflow guards keep the jobs scoped to Crane.

For a concrete policy example, a contributor with write access can post `/fs-code` once an issue is ready. Triage cannot make that decision automatically. A review can request changes, but a positive review does not grant approval to merge.

Verification commands were a separate lesson from the pilot. An unqualified `go test ./...` can reach suites that require a cluster. A compile-only E2E check proves the packages build; it does not prove a migration works. The pilot's shared Make targets and contributor guidance were recommended for transfer independently of the installation PR. Do not present them as prerequisites shipped by that PR.

## 6. Deploy to upstream and verify a real run

**10:00–11:30 · Deployment**

Merging the configuration enables dispatch. A published result shows that an agent actually ran.

| | |
| --- | --- |
| Nov 23 | [PR #1155](https://github.com/migtools/crane/pull/1155) enabled v0.57.0. A human requested a regression test on issue #822; the code agent opened [PR #1158](https://github.com/migtools/crane/pull/1158). |
| Nov 25 | [PR #1159](https://github.com/migtools/crane/pull/1159) upgraded to v0.57.1 and assigned models by role. Code uses Opus; the pi review agent uses Sonnet and delegates specialist checks. |
| Nov 29–30 | On [PR #1173](https://github.com/migtools/crane/pull/1173), review and fix posted results to GitHub. A human approved the updated documentation before merge. |

**Speaker notes**

Open the Actions run linked from an agent's status comment and look for the job for that role. A workflow can finish successfully after routing an event without running an agent. Pair the job with the comment or commit it produced. On #1173 the review artifact recorded six successful child runs: four on Gemini and two on Opus. That is evidence for this review, not proof that every configured role has run.

## 7. Repository demo: fix the export tutorial

**11:30–14:00 · GitHub walkthrough**

The tutorial set `NAMESPACE=demo-app`, but the sample output still said `my-app`.

| | |
| --- | --- |
| 1. Request | Open the contributor's [second `/fs-fix` comment](https://github.com/migtools/crane/pull/1173#issuecomment-7264559421). It names the namespace and the incorrect phase counters. |
| 2. Inspect | Open the [resulting commit](https://github.com/migtools/crane/pull/1173/commits/1bea390832b582122bf3dfccea308f43551ff604). Check the example against the instruction. |
| 3. Decide | Read the [final review](https://github.com/migtools/crane/pull/1173#issuecomment-7261927782), then find the human approval and merge in the [PR timeline](https://github.com/migtools/crane/pull/1173). |

**Speaker notes**

Open the three tabs in advance. Spend 30 seconds on the request, one minute on the diff, and one minute on the final review and merge. No live agent launch is needed.

The first edit had already replaced the obsolete export output. Ask the audience to look specifically for `demo-app` and the fetched/skipped CRD counts in the second edit. Those details make the review checkable even for someone who has never run Crane. In the final review, point out that both findings were resolved, then scroll to the human approval. If GitHub is unavailable, the slide gives the same walkthrough: the human supplied a concrete correction, the agent changed the example, and a reviewer decided whether to merge.

## 8. What to take back to your repository

**14:00–15:00 · Conclusion and links**

Start with one issue or PR whose outcome you can check. Verify model access and GitHub publishing separately, then inspect the change through your normal review process.

| | |
| --- | --- |
| Onboarding records | [move-crane / fullsend-ai](https://github.com/aufi/move-crane/tree/main/fullsend-ai) — pilot notes, setup decisions, and run evidence. |
| Fullsend | [fullsend-ai / fullsend](https://github.com/fullsend-ai/fullsend) — agent platform and documentation. |
| Crane | [migtools / crane](https://github.com/migtools/crane) — the enrolled repository and its contributor guides. |

**Speaker notes**

If you are repeating the onboarding, start with the first link for the record of what we tried. Use the second for the platform itself, and the third to see the configuration and how contributors use it today. The most useful first run is one where you can point to a specific issue, a named agent job, and a result that a maintainer checked.

End the talk at 15:00. Leave the links visible for five minutes of questions. If needed, open with: Which issue in your repository would make a good first run, and what would count as success?

### Presenter references (not additional slides)

- [Pilot deployment](FULLSEND_ENMAAS_DEPLOYMENT_2026-11-13.md), [agent validation](FULLSEND_ENMAAS_AGENT_VALIDATION_2026-11-13.md), and [which repository changes to carry over](FULLSEND_PILOT_TRANSFER_ANALYSIS_2026-11-20.md)
- [GitHub App identities](FULLSEND_MIGTOOLS_GITHUB_IDENTITY.md), [WIF and model-access troubleshooting](FULLSEND_WIF_ALLOWLIST_MR.md), and [setup record](FULLSEND_CRANE_SETUP_RECORD_2026-11-20.md)
- [Deployment record](FULLSEND_CRANE_DEPLOYMENT_2026-11-23.md), [v0.57.1 upgrade notes](FULLSEND_CRANE_UPGRADE_2026-11-24.md), and [mixed-model review run](https://github.com/migtools/crane/actions/runs/46303706131)
