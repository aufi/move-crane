# Crane Fullsend token analysis, November 24, 2026

## Main findings

Seven completed agent runs account for 8,503,630 recorded tokens across uncached input, cache creation, cache reads, and output. Claude Code reports a combined cost of USD 11.56235635. Two reviews account for USD 8.61213715, or 74.5% of that cost. All seven parent agents ran Opus 5.5 with high effort.

The largest avoidable work is review orchestration. The parent model reads extensive procedures, constructs full prompts for each reviewer, reads the generated prompts back, and emits their contents again as Agent arguments. Independent reviewers then read overlapping files. A single new 87-line test received six specialist passes and cost USD 4.3208, compared with USD 0.7564 for its implementation.

There are also smaller, confirmed costs from automatic re-triage after issue edits, rediscovery of repository conventions, and tool errors that cause the agent to regenerate output. The recorded runs do not show a retry-loop or uncontrolled fix-loop explanation for the cost.

The [run inventory](FULLSEND_CRANE_RUN_INVENTORY_2026-11-24.md) links all 55 workflows, all seven artifacts, and the local exact-log snapshot. This analysis inspected the deployed Fullsend commit `3381ce46ba810d0f4cefe64905b0e6bc3ce36b48` and fleet commit `41f89529863ea6c26e804a348f56953423d294a3`, both v0.57.0.

## Measured usage

All inference runs below started on November 23. Every completed run used one validation iteration.

| Run | Agent and subject | Uncached input | Cache creation | Cache reads | Output | Runtime USD |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| [45217344740](https://github.com/migtools/crane/actions/runs/45217344740) | triage #822 after edit | 14 | 56,568 | 138,248 | 3,749 | 0.38552560 |
| [45211618845](https://github.com/migtools/crane/actions/runs/45211618845) | review #1158 | 94 | 499,241 | 2,275,955 | 75,585 | 4.32080255 |
| [45210107091](https://github.com/migtools/crane/actions/runs/45210107091) | code #822 | 38 | 79,962 | 894,026 | 8,883 | 0.75642720 |
| [45209090734](https://github.com/migtools/crane/actions/runs/45209090734) | review #885 | 118 | 442,532 | 2,893,846 | 82,831 | 4.29133460 |
| [45208453175](https://github.com/migtools/crane/actions/runs/45208453175) | manual triage #822 | 24 | 99,456 | 243,970 | 10,166 | 0.74949000 |
| [45204552514](https://github.com/migtools/crane/actions/runs/45204552514) | triage #1157 after edit | 18 | 55,068 | 187,092 | 4,824 | 0.40931040 |
| [45202357811](https://github.com/migtools/crane/actions/runs/45202357811) | initial triage #1157 | 26 | 86,689 | 357,385 | 7,222 | 0.64946600 |
| Total | | 332 | 1,319,516 | 6,990,522 | 193,260 | 11.56235635 |

| Served model | Output tokens | Cache creation | Cache reads | Runtime USD |
| --- | ---: | ---: | ---: | ---: |
| Claude Opus 5.5 | 165,310 | 1,127,905 | 6,195,905 | 10.18601800 |
| Claude Sonnet 4.6 | 27,950 | 191,611 | 794,617 | 1.37633835 |

No completed inference used Haiku, fix, retro, or prioritize in this snapshot. The failed fork fix was rejected before agent execution. A second review workflow for #1158 was cancelled with zero job steps, so it is not evidence of a second billed review.

### How to interpret these numbers

- Cache reads account for 82.2% of the token counters above. They are repeated input, not 6.99 million newly generated tokens, and must be priced using the provider's cache-read rate. Caching is active; these counts do not show that it is broken.
- The 35,738 recorded reasoning tokens are a breakdown already included in Claude output. Adding them to the total would double-count them.
- Fullsend takes Claude's aggregate token totals from `modelUsage`, including children. Do not add the child transcripts or `per_model_usage` to `metrics.json` again.
- Claude Code's reported dollars are not a reconciled Google Cloud invoice. Fullsend records `result.total_cost_usd` without its own pricing calculation. Compare the Vertex billing SKUs for this period if actual project charges differ. The snapshot excludes independent smoke tests and any other consumers of the GCP project.
- Transcript snapshots can repeat a tool-use ID, and the parent event stream also carries child events. Tool investigation here deduplicated tool-use IDs and distinguished child events with `parent_tool_use_id`. Repeated serialization alone is not evidence of a repeated execution.

Sources: [metrics contract](https://github.com/fullsend-ai/fullsend/blob/3381ce46ba810d0f4cefe64905b0e6bc3ce36b48/docs/cli/run.md#metricsjson-fields), [cost contract](https://github.com/fullsend-ai/fullsend/blob/3381ce46ba810d0f4cefe64905b0e6bc3ce36b48/docs/guides/infrastructure/distributed-tracing.md#cost-data-contract), and each run's original `metrics.json`.

## Confirmed causes and evidence

### 1. Review spends model output on building its own instructions

The shipped `pr-review/SKILL.md` is 68,688 bytes and 1,464 lines. It requires the orchestrator to read each persona body, include a meta-prompt verbatim, include linked skills for documentation and risk, add a context package, and emit the combined text in each spawn call. This is an explicit upstream procedure, rather than solely poor task wording in Crane.

| Review | Changed files / lines | Executed children | Combined Agent prompt characters | Largest observed parent request input context |
| --- | --- | ---: | ---: | ---: |
| #885 | 2 / 151 | 7 | 93,767 | 165,614 tokens |
| #1158 | 1 / 87 | 6 | 107,672 | 183,791 tokens |

Character counts are lengths of unique Agent `prompt` arguments, not token estimates. Context sizes sum the request's uncached, cache-creation, and cache-read input counters. They are per-request maxima, not additional tokens to add to the run totals.

For #1158, the six generated prompts range from 12,693 to 24,841 characters each. The parent first generates a Python prompt builder, reads all six complete prompt files into its context, then supplies the composed text in the Agent calls. The six Read results alone contain about 116,000 characters, including tool line formatting. For #885 it prints persona definitions and linked skills before emitting seven composed prompts.

Evidence in the artifact for run `45211618845`:

```text
fs-rev-9251c5dbc0a9/iteration-1/output.jsonl
  line 40        Write /tmp/promptgen/gen.py
  line 42        Generate composed sub-agent prompts
  lines 60-70    Read all six complete prompt files

fs-rev-9251c5dbc0a9/iteration-1/transcripts/
  review-1bedfc9f-a0d2-42e1-9c0c-188b64f80387.jsonl
  lines 144-153  First valid records of all six Agent calls
```

Source requirement: [review orchestration, step 4](https://github.com/fullsend-ai/agents/blob/41f89529863ea6c26e804a348f56953423d294a3/skills/pr-review/SKILL.md#4-dispatch-sub-agents).

The highest-impact engineering improvement is to stage trusted persona instructions and a shared context package deterministically, then dispatch with short references. A caller should not need to have Opus regenerate a 20 KB risk prompt. That requires changing the review skill or upstream runtime integration. Switching the parent's model alone changes its price and possibly behavior, but does not remove this procedure.

### 2. Specialist selection is broad for test-only work

The #1158 review executed correctness, security, style, intent, documentation, and risk. Its final result was a comment with `Looks good to me`, no findings, and risk score 1. The runtime still reports 75,585 output tokens across the parent and children.

Specific rediscovery included:

- Style searched for tests and read four existing Go test files to infer conventions for one new root-package test.
- Documentation listed documentation files, searched identifiers, and read installation and development/testing documents despite there being no production behavior change.
- Risk ran a metadata script and inspected Git history. The parent had already fetched PR metadata and file statistics.
- Labeling fetched the repository's label catalog and recent PRs to infer conventions, ultimately adding no labels.

The source explains part of this behavior. `style-conventions` has `always: true`. `docs-currency` runs when "The repository has documentation files", which includes essentially every Crane PR. The label skill explicitly asks for research on recent issue-label conventions.

For #885, this work was not wholly wasted. Correctness found two assertions that could pass because Kubernetes creates `kube-root-ca.crt` automatically. The challenger removed unrelated or weaker findings, leaving those two medium findings in the final result. Retain that demonstrated value when reducing review breadth.

Sources: [style selection](https://github.com/fullsend-ai/agents/blob/41f89529863ea6c26e804a348f56953423d294a3/skills/pr-review/sub-agents/style-conventions.md), [documentation selection](https://github.com/fullsend-ai/agents/blob/41f89529863ea6c26e804a348f56953423d294a3/skills/pr-review/sub-agents/docs-currency.md), [label-convention research](https://github.com/fullsend-ai/agents/blob/41f89529863ea6c26e804a348f56953423d294a3/skills/issue-labels/github/SKILL.md#step-3-research-labeling-conventions), and the child transcripts in both review artifacts.

### 3. All parent agents inherit Opus and high effort

Crane's deployed agent entries do not override `model` or `effort`. The pinned fleet harnesses select `model: opus` and `effort: high` for triage, review, and code. The served parent model in all seven metrics files is `claude-opus-5-5`.

Opus accounts for 88.1% of the runtime-reported dollars. This includes Opus review children as well as parent work. It does not mean that changing only the review parent removes 88.1% of the cost.

`REVIEW_FINDING_SEVERITY_THRESHOLD: medium` controls which findings reach the user. `REVIEW_RISK_VERDICT_THRESHOLD: 1` gates approval. Neither limits token usage, the number of reviewers, or model effort. Both settings were already active during the expensive reviews.

Sources: [triage harness](https://github.com/fullsend-ai/agents/blob/41f89529863ea6c26e804a348f56953423d294a3/harness/triage.yaml), [review harness](https://github.com/fullsend-ai/agents/blob/41f89529863ea6c26e804a348f56953423d294a3/harness/review.yaml), and the run metrics.

### 4. Issue edits can repeat investigation with little new task information

Issue #1157 ran initial triage and then another triage after the reporter added a link to the personal-pilot issue. The second run fetched edit history, rechecked PR #1054 and issue #712, looked at the pilot issue, searched open PRs, and rechecked framework helpers. It asked substantially the same scope question. Its cost was USD 0.4093104.

The exact result reasoning includes:

> Re-triage after the reporter edited the body. The only change was adding a link to the pilot issue ... the scenario and acceptance criteria are unchanged, and nobody has answered the prior question. All prior findings still hold and were re-verified.

Issue #822 also received a second triage on an `edited` event after code and review had completed. It found the now-open PR #1158 and reported work in progress for USD 0.3855256. Its `Route` log explicitly records `EVENT_ACTION: edited`.

These two re-triages total USD 0.794836. They are useful candidates for controlled manual dispatch or change-sensitive preflight, but their entire cost should not be labelled useless: the second #822 run did discover the newly opened PR.

### 5. Output-directory and shell-scanner errors add avoidable turns

Every completed triage initially tries to write a full result before creating `$FULLSEND_OUTPUT_DIR`. The write fails, then the agent creates the directory and regenerates the result. This occurs within one successful validation iteration; it is not a second Fullsend iteration.

Exact error output from the first #1157 triage:

```text
Exit code 1
/bin/bash: line 15: /sandbox/workspace/output/agent-result.json: No such file or directory
FAIL: output file not found: /sandbox/workspace/output/agent-result.json
```

For that run, the failing call is at parent transcript line 103 and the repeated result at line 109. Equivalent failures occur in the other three triage transcripts. The first #822 result is particularly long, so regenerating it is more expensive than one small corrective command.

Both review parents also lose a tool attempt while composing prompts with shell functions/heredocs. The sandbox returns:

```text
PreToolUse:Bash hook error: Tirith [HIGH] analysis_incomplete: Nested executable body could not be resolved
```

The exact error continues with supported shell syntax guidance in the original transcript. #1158 then writes a Python generator instead. The fix is to ship a compatible deterministic prompt-preparation script or simplify that step, rather than make every run rediscover a command form the scanner accepts.

The initial #1157 triage additionally sends a malformed GraphQL integer argument. GitHub returns `Variable $number of type Int! was provided invalid value`. Existing tested data-fetching helpers would avoid this small detour.

### 6. Many workflow events do not imply many model calls

Most workflows created by agent comments, labels, or review events are routing-only or skipped. For example, the attempted fix for fork PR #885 fails in routing with:

```text
Fork PR detected (head=aufi/crane, base=migtools/crane) — fix agent blocked
```

This event consumes Actions infrastructure, but no fix inference is evidenced. Likewise, duplicate workflow events around #1158 were skipped, deduplicated, or cancelled before the extra review job started. Do not attribute the 55-workflow count directly to model spending.

## What to provide before an agent starts

Put stable rules in a short trusted repository guide or a uniquely named skill. Prepare changing facts once per run, pinned to the checked-out revision or PR head. The following items address observed discovery work.

| Repeated discovery | Useful supplied information | Verification still needed |
| --- | --- | --- |
| Test layout and conventions | Exact target package, two relevant example files, cleanup and assertion conventions, expected MTA identifier | Inspect the changed test and its direct helpers |
| How to run checks | Maintained cluster-free unit/build commands and the exact CI package selection; identify cluster-backed suites explicitly | Run the selected checks on the candidate |
| Module-path regression #822 | `golang.org/x/mod` is already a dependency; intended API `zip.CheckDir`; original defect fixed by #799; new scope is a regression test, installation docs excluded | Confirm dependency/version and test the injected bad filename against the candidate |
| Checksum coverage #1157 | Existing `e2e-tests/tests/tier1/mta_887_verify_flag_checksum_test.go`, PR #1054, existing `Verify` option and `MD5SumFile` helper; specify whether to extend this test | Inspect those exact paths once and compare requested assertions |
| PR metadata, issues, and diff | One fetched metadata JSON, changed-file manifest, head files, diff, commit messages, and concise linked-issue context | Pin to the correct head; check whether the head changed before publishing |
| Label conventions | Explicit mapping for the existing repository labels and a rule about retaining human labels | Validate against the current label catalog; no need to sample 50 recent PRs |
| Sandbox capabilities | Tool availability by agent image, including that the observed triage image lacks Go | Refresh when changing the image |
| Risk metadata | File/line counts, changed paths, CI/config changes, and Git-history signals computed by scripts | Preserve the risk result and current approval policy |

Do not solve this by putting a large repository dump into every prompt. Supply a compact index and focused facts. Claims supplied in issue text should guide a targeted check rather than suppress verification. In particular, identifying already implemented checksum coverage prevented duplicate work in #1157.

## Recommended configuration changes

### First experiment: lower parent cost and control re-triage

Edit the existing named entries in `.fullsend/config.yaml`, preserving their source pins, environment overrides, and other agents:

```yaml
agents:
  - name: triage
    model: claude-sonnet-4-6
    effort: low
    trigger: >-
      event.entity.kind == "work_item"
      && event.transition.kind == "comment_added"
      && has(event.transition.comment.command)
      && event.transition.comment.command == "/fs-triage"
      && event.actor.kind == "human"
  - name: review
    model: claude-sonnet-4-6
    effort: medium
```

Sonnet 4.6 already completed child inference in these runs. This makes it a grounded first comparison target. Measure the quality and token effect of the lower effort; a lower effort is not a guaranteed percentage reduction. Keep code/fix on their existing settings until there is a measured reason to change them.

The triage trigger above is manual-only, so it omits both automatic opened/edited handling and `ready-for-triage` label dispatch, including labels added to split sub-issues. If automatic triage on new issues is desired, retain an `opened` arm and omit only `edited`, following the documented built-in expression and its skip-label guard.

For a separately measured manual-review experiment, add this to the existing review entry:

```yaml
trigger: >-
  event.transition.kind == "comment_added"
  && has(event.entity.linked_change_proposal)
  && has(event.transition.comment.command)
  && event.transition.comment.command == "/fs-review"
  && event.actor.kind == "human"
```

This also changes automatic re-review behavior after fix-agent pushes. It reduces when reviews run, not the cost of one review. The current review deduplication already avoided extra completed inference on #1158.

The complete two-agent test configuration with the deployed source pins, these model/effort overrides, both manual triggers, and the current triage/review environment policy passed `fullsend lint --forge github` using CLI v0.57.0. It had zero errors and five inherited warnings about host-file/environment precedence and deprecated fleet fields. The test configuration is at `/tmp/opencode/fullsend-audit-configs/.fullsend/config.yaml`.

### Reduce optional review work through supported skill overrides

An optional configuration-only experiment can remove the style persona:

```yaml
agents:
  - name: review
    harness:
      skills:
        - skills/pr-review:
            sub-agents/style-conventions.md: null
```

This is a deliberate coverage change: repository-specific style checks will stop. The fragment was also linted successfully against v0.57.0 with the existing pinned review harness. It preserves other personas and existing settings when merged into the current entry.

A better targeted follow-up is a per-file replacement of `sub-agents/docs-currency.md` that narrows its `when` to actual public behavior, CLI/API, or documentation changes. Its current trigger is merely the presence of documentation in the repository. Keep documentation review for changes that need it. For style, a custom persona can use a supplied convention index instead of discovering it from unrelated test files.

Preserve correctness and the demonstrated challenger pass. Keep risk assessment enabled and the current verdict threshold while it enforces the team's temporary approval policy. First move its deterministic metadata work into shared preparation rather than disabling the policy to save tokens.

Replace `issue-labels` through an explicit skill-identity override if adopting a fixed labeling policy. A same-named repository skill is shadowed by the harness-loaded built-in skill and is not a reliable replacement.

### Runtime and schema constraints

- `agents[].model` controls the parent. Claude Code resolves native child model aliases separately. Changing review's parent to Sonnet leaves explicit Opus correctness/security/challenger children on Opus.
- `agents[].subagents` is not the Claude Code child-routing mechanism. Use persona-file overrides or Claude Code tier environment settings through a composed harness when intentionally changing child models.
- An inline `agents[].harness.env` block may override variables already declared by the harness. It cannot introduce arbitrary new variables. For example, adding `ANTHROPIC_DEFAULT_OPUS_MODEL` needs a suitable composed harness declaration rather than an unvalidated inline key.
- Do not add invented `max_tokens`, `max_cost_usd`, or `max_turns` config keys. v0.57.0 documents runtime exit reasons for behavioral limits, not a general repo configuration budget with those names.
- `timeout_minutes` is a time limit, not a token ceiling. If changing review's timeout, update its `TIMEOUT_SECONDS` mirror too. A short timeout can kill the review before it produces a useful result.

Sources: [agent settings and inline-harness constraints](https://github.com/fullsend-ai/fullsend/blob/3381ce46ba810d0f4cefe64905b0e6bc3ce36b48/docs/reference/config-reference.md#agents), [manual routing examples](https://github.com/fullsend-ai/fullsend/blob/3381ce46ba810d0f4cefe64905b0e6bc3ce36b48/docs/guides/user/customizing-agents.md#choosing-when-triage-and-prioritize-run), [per-file skill overrides](https://github.com/fullsend-ai/fullsend/blob/3381ce46ba810d0f4cefe64905b0e6bc3ce36b48/docs/guides/user/customizing-with-skills.md#overriding-single-files-in-a-skill), [Claude model routing](https://github.com/fullsend-ai/fullsend/blob/3381ce46ba810d0f4cefe64905b0e6bc3ce36b48/docs/runtimes/claude.md#models), [limits versus budget configuration](https://github.com/fullsend-ai/fullsend/blob/3381ce46ba810d0f4cefe64905b0e6bc3ce36b48/docs/problems/cross-run-memory.md).

## Execution order and acceptance

1. Fix output-directory creation before result writing, and use a shipped scanner-compatible prompt builder. These directly address errors observed in every triage and both reviews.
2. Supply a compact Crane testing/convention guide and a fixed labeling policy. Record the exact revision used for each run.
3. Compare Sonnet/low triage with the existing Opus/high baseline on the same small issue set. Separately evaluate removing automatic re-triage on body edits.
4. Compare the existing review with a Sonnet/medium parent, then adjust optional style/documentation dispatch in a separate comparison.
5. Prioritize upstream deterministic review-context preparation and short child dispatch. This addresses prompt copying rather than only changing its price.

For #885, require the optimized reviewer to retain the two real ConfigMap-related assertion findings. For #1158, require it to avoid invented findings and preserve the manual-review verdict policy. For triage, require it to recognize existing work, reuse prior findings, and avoid a duplicate implementation. Report parent and child model usage, cache creation/read counts, output, tool errors, and runtime USD separately. Reconcile actual Vertex charges when comparing spending.

No live optimization runs were launched for this analysis. The recorded savings opportunities are supported by transcripts and linted configuration, but percentage savings from the proposed changes need a controlled comparison.
