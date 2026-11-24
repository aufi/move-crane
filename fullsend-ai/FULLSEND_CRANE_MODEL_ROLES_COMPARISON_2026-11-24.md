# Fullsend model roles compared with Crane

Analysis date: November 24, 2026.

Version follow-up: [the prepared v0.57.1 upgrade](FULLSEND_CRANE_UPGRADE_2026-11-24.md)
adds Claude Code support for `agents[].subagents`. Statements below about
that map being unavailable on Claude apply to the inspected v0.57.0.
Crane's mixed Claude/Gemini review still uses pi after the upgrade.

## Recommendation

Adopt upstream's division of work: Opus for implementation and demanding review checks, Sonnet for triage, fixes, retrospectives, and review orchestration, and a Flash model for bounded auxiliary review tasks. Move review to pi when adopting per-persona model routing.

Make the change in two stages. First change the parent models that already have verified Vertex access. Then test pi review and Gemini auxiliary reviewers. Keep correctness and security on Vertex Opus until an approved GPT gateway is available. This preserves the role split without adding a new provider dependency to the first experiment.

## Compared revisions

- Upstream [`.fullsend/config.yaml`](https://github.com/fullsend-ai/fullsend/blob/c490b50a3e569bd4585025868c5e08c1951706d0/.fullsend/config.yaml), read from `main` at `c490b50a3e569bd4585025868c5e08c1951706d0`.
- Local `../crane/.fullsend/config.yaml`, with checkout HEAD `bc4cf4f33e79fd86c20fab1e297e21ad6798c344` and no changes to that configuration at inspection time.
- Crane workflows pin Fullsend v0.57.0, `3381ce46ba810d0f4cefe64905b0e6bc3ce36b48`. All six harnesses pin fleet v0.57.0, `41f89529863ea6c26e804a348f56953423d294a3`.

The upstream installation follows a reusable workflow on `main`; its configuration is managed by `fullsend repos`. Crane uses explicit source pins. The model overrides below can retain those pins.

## Agent assignments

| Agent | Upstream configuration | Current Crane effective setting | Recommended Crane setting |
| --- | --- | --- | --- |
| code | Claude Code, Opus | Claude Code, Opus | Keep |
| fix | Claude Code, Sonnet | Claude Code, Opus | Sonnet |
| triage | Claude Code, Sonnet | Claude Code, Opus | Sonnet |
| retro | Claude Code, Sonnet, manual-only | Claude Code, Opus, automatic and manual | Sonnet, manual-only |
| review parent | pi, Sonnet | Claude Code, Opus | pi, Sonnet after a runtime comparison |
| prioritize | pi, Gemini 3.8 Flash | Claude Code, Opus, request-only | pi, Gemini after access validation; retain request-only |

The upstream file sets no `effort` overrides. Crane's pinned fleet harnesses use high effort. Lowering effort would be an additional experiment, not a copy of upstream policy.

### Review personas

| Persona | Upstream | Current Crane on Claude Code | Recommended first pi configuration |
| --- | --- | --- | --- |
| correctness | `gateway/gpt-6.1-sol` | Opus 5.5 | Vertex Opus 5.5 |
| security | `gateway/gpt-6.1-sol` | Opus 5.5 | Vertex Opus 5.5 |
| challenger | `opus` | Opus 5.5 when findings exist | Vertex Opus 5.5 |
| docs-currency | Gemini 3.8 Flash | Sonnet 4.6 | Gemini 3.8 Flash |
| intent-coherence | Gemini 3.8 Flash | Sonnet 4.6 | Gemini 3.8 Flash |
| risk-assessment | Gemini 3.8 Flash | Sonnet 4.6 | Gemini 3.8 Flash |
| style-conventions | Gemini 3.8 Flash | Sonnet 4.6 | Gemini 3.8 Flash |
| cross-repo-contracts | No override, inherits persona | Sonnet tier | Explicit Vertex Sonnet 4.6 |
| security-triage | No override, inherits persona | Haiku tier | Explicit Vertex Haiku 4.5 |

Not every registered persona executes on every PR. The earlier Crane artifacts confirm Opus and Sonnet execution; they do not show a completed Haiku pre-pass.

## Stage 1: change the parent models

Edit the existing entries, retaining `source`, `enabled`, and existing `harness` blocks:

```yaml
agents:
  - name: triage
    model: claude-sonnet-4-6
  - name: fix
    model: claude-sonnet-4-6
  - name: retro
    model: claude-sonnet-4-6
    trigger: >-
      event.transition.kind == "comment_added"
      && has(event.transition.comment.command)
      && event.transition.comment.command == "/fs-retro"
      && event.actor.kind == "human"
  - name: review
    model: claude-sonnet-4-6
```

These are fields to merge into the current entries, not a replacement agent list. Keep code on Opus. Prioritize can use Sonnet temporarily while its Gemini route is being validated.

Explicit Sonnet 4.6 provides a comparison using a model already exercised by Crane's live reviewers. Upstream uses the alias `sonnet`, which Fullsend v0.57.0 resolves to Sonnet 5.5 with a Sonnet 4.6 model-not-served fallback. Sonnet 5.5 also passed Crane's standalone WIF smoke test, but that does not establish its agent quality or its comparative cost. Use an explicit generation when measuring a change.

This first step reduces the use of Opus for coordination. It does not change the models of Claude Code's native review children.

## Stage 2: use pi for explicit review routing

After validating Gemini access, merge these fields into the existing review entry:

```yaml
runtime: pi
model: anthropic-vertex/claude-sonnet-4-6
subagents:
  correctness: anthropic-vertex/claude-opus-5-5
  security: anthropic-vertex/claude-opus-5-5
  challenger: anthropic-vertex/claude-opus-5-5
  docs-currency: google-vertex/gemini-3.8-flash
  intent-coherence: google-vertex/gemini-3.8-flash
  risk-assessment: google-vertex/gemini-3.8-flash
  style-conventions: google-vertex/gemini-3.8-flash
  cross-repo-contracts: anthropic-vertex/claude-sonnet-4-6
  security-triage: anthropic-vertex/claude-haiku-4-5
```

For prioritize, set `runtime: pi` and `model: google-vertex/gemini-3.8-flash`, preserving its current request-only trigger.

Pi supports this per-persona model map in v0.57.0 and can use Vertex credentials for Gemini. Gemini model availability, project policy, and quota still need validation in `mta-ops-fs-agents`; the recorded Claude smoke tests do not validate Gemini. The current fleet images include pi.

Claude Code resolves native child aliases separately and does not use `agents[].subagents` for this routing. Copying only the upstream subagent map while keeping `runtime: claude` would not implement the intended assignment. On pi, named persona overrides take priority over persona frontmatter; `subagents.default` does not override personas that already name a model.

Pi's children default to medium thinking. This is independent of the parent's high effort. A runtime change therefore needs an end-to-end comparison, not only YAML validation.

## GPT correctness and security are a later decision

The upstream config uses an OIDC inference gateway with `gpt-6.1-sol` declared as `api: openai-responses`. The gateway is separate from Vertex WIF. Crane's repository would need explicit authorization by its operator before using that endpoint.

With gateway access arranged, the relevant changes would be:

```yaml
subagents:
  correctness: gateway/gpt-6.1-sol
  security: gateway/gpt-6.1-sol
```

The repository also needs the operator-provided `inference.gateway` URL, audience, and model catalog. Other Vertex models can continue using their existing route in the same run. No OpenAI API key is required by the documented OIDC gateway route.

The configuration shows that upstream chooses GPT for those roles. It does not establish that GPT is cheaper or more accurate than Opus for Crane's Go/Kubernetes changes. Compare both against concrete defects before adopting that substitution.

## Preserve Crane policy and measure the remaining overhead

Retain the medium finding threshold, enabled risk assessment, verdict threshold 1, disabled triage auto-code, and repository-scoped issue targets. The model change does not require replacing those settings with upstream defaults.

The [earlier audit](FULLSEND_CRANE_TOKEN_ANALYSIS_2026-11-24.md) attributed 74.5% of runtime-reported cost to two reviews. This makes the review parent the first optimization target. Pi provides explicit routing and different child execution, but a runtime/model change alone does not prove that the skill stops copying long prompts or exploring overlapping context. Measure cache creation, cache reads, output tokens, and parent/child usage rather than only the total dollar estimate.

For acceptance, the optimized review should retain the two useful ConfigMap assertion findings in PR #885, avoid invented findings on PR #1158, and preserve the manual-review verdict policy. Compare parent and child models separately.

## Validation performed

A complete candidate preserving all six fleet pins and Crane policy is at:

```text
/tmp/opencode/crane-role-model-proposal/.fullsend/config.yaml
```

It includes the stage 2 pi/Gemini configuration, explicit parent models, and manual-only retro. Fullsend v0.57.0 lint resolved all six harnesses with zero errors and 15 warnings from fleet environment/host-file precedence and deprecated fields. Lint does not establish endpoint access, model availability, or successful agent execution. No live inference was started and the Crane configuration was not edited.

## References

- [Upstream model assignments at the inspected revision](https://github.com/fullsend-ai/fullsend/blob/c490b50a3e569bd4585025868c5e08c1951706d0/.fullsend/config.yaml)
- [Pi persona model precedence](https://github.com/fullsend-ai/fullsend/blob/3381ce46ba810d0f4cefe64905b0e6bc3ce36b48/docs/runtimes/pi.md#the-rules)
- [Pi child thinking level](https://github.com/fullsend-ai/fullsend/blob/3381ce46ba810d0f4cefe64905b0e6bc3ce36b48/docs/runtimes/pi.md#thinking-level)
- [Claude parent and native-child model selection](https://github.com/fullsend-ai/fullsend/blob/3381ce46ba810d0f4cefe64905b0e6bc3ce36b48/docs/runtimes/claude.md#models)
- [Inference gateway enrollment and mixed routes](https://github.com/fullsend-ai/fullsend/blob/3381ce46ba810d0f4cefe64905b0e6bc3ce36b48/docs/guides/user/inference-gateway.md)
