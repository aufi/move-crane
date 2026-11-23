# Fullsend deployment to migtools/crane main

## Deployment status

Fullsend is deployed on the `main` branch of `migtools/crane` through
[PR #1155](https://github.com/migtools/crane/pull/1155).

| Item | Deployed value |
| --- | --- |
| Merge time | November 23, 2026, 14:14:17 UTC |
| Merge commit | `bc4cf4f33e79fd86c20fab1e297e21ad6798c344` |
| PR head at merge | `d6731f3387783560b3b6179143898be3e71c5acf` |
| Fullsend | v0.57.0, `3381ce46ba810d0f4cefe64905b0e6bc3ce36b48` |
| Fleet agents | v0.57.0, `41f89529863ea6c26e804a348f56953423d294a3` |
| Runtime | Claude Code, `runtime: claude` |
| Backend | Google Vertex AI, location `global` |
| Inference project | `mta-ops-fs-agents`, selected by `VERTEX_PROJECT_ID` |
| Authentication | GitHub Actions OIDC through the central ITPC WIF provider selected by `VERTEX_WIF_PROVIDER` |
| GitHub identity | Short-lived GitHub App tokens from `https://mint.fullsend.sh` |
| Enabled agents | triage, review, code, fix, retro, prioritize |

The deployment targets the upstream Crane repository, replacing the earlier
personal pilot as the active installation. Agent sources are referenced
directly from `.fullsend/config.yaml`, pinned by commit and SHA-256 integrity
hash. Native model selection follows upstream harnesses and personas.

## Deployed behavior

- Triage has `TRIAGE_AUTO_CODE: "off"` in both runner and sandbox environments.
  It does not automatically promote an issue into implementation. `/fs-code`
  and the upstream `ready-to-code` label route remain available under upstream
  authorization rules.
- Review publishes medium-or-higher findings. It temporarily withholds formal
  `APPROVED` reviews until Fullsend earns the team's trust. Risk assessment is
  enabled with threshold 1 in both environments, converting positive verdicts
  to comments requiring manual review. `REQUEST_CHANGES` remains available.
- Prioritize is request-only. Other agent routing follows the selected upstream
  defaults, including eligible review-triggered fixes and retrospectives.
- GitHub workflow jobs are scoped to `migtools/crane`, and PR events use the
  v0.57.0 `pull_request` shim.
- Both Fullsend workflows reuse `VERTEX_PROJECT_ID` and `VERTEX_WIF_PROVIDER`
  repository variables through the upstream reusable workflow interface.
- The standalone Vertex WIF smoke-test workflow remains available for future
  model availability and authentication checks.

Parent agents select Opus 5.5. The native Sonnet tier is pinned upstream to
Sonnet 4.6; the documented native Haiku default is Haiku 4.5. Access to those
models through repository-scoped WIF has passed standalone smoke tests.

## Validation status

| Capability | Status |
| --- | --- |
| Configuration and workflow deployment on upstream `main` | Complete |
| Repository WIF exchange and selected Vertex model access | Working |
| Fullsend GitHub App token minting and end-to-end agent execution | Live agent validation remains pending |
| Native subagent model selection and long-running credential refresh | Live agent validation remains pending |

The merge confirms deployment. It does not establish successful execution of
every agent. A routing-only successful workflow is not an agent validation run.

## Operational documentation

- [Developer guide](https://github.com/migtools/crane/blob/main/docs/development/fullsend.md)
- [Setup and operations](https://github.com/migtools/crane/blob/main/docs/development/fullsend_setup.md)
- [Vertex WIF smoke test](https://github.com/migtools/crane/blob/main/docs/development/vertex-wif-smoke-test.md)
- [Deployment commit](https://github.com/migtools/crane/commit/bc4cf4f33e79fd86c20fab1e297e21ad6798c344)
- [Original plan and historical installation outline](FULLSEND_ENMAAS_PLAN.md)
- [Earlier setup guide snapshot and model smoke-test evidence](FULLSEND_CRANE_SETUP_RECORD_2026-11-20.md)
