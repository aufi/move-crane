# Crane Fullsend upgrade to v0.57.1

Prepared November 24, 2026. This records local changes in the Crane checkout,
not a deployed upgrade. Both GitHub repositories identify v0.57.1 as their
latest stable release at inspection time.

## Version changes

| Component | Previous | Prepared version |
| --- | --- | --- |
| Fullsend workflows and CLI | v0.57.0, `3381ce46ba810d0f4cefe64905b0e6bc3ce36b48` | v0.57.1, `d11de3ea0dde5aa652110b6716c19e000c426df7` |
| Fleet harnesses | v0.57.0, `41f89529863ea6c26e804a348f56953423d294a3` | v0.57.1, `ea29de9bb8b1729b04c0597b48a5c7aae62deb71` |
| Sandbox pi | 1.5.0 | 1.6.0 |
| Sandbox Claude Code | 2.1.306 | 2.1.306 |
| OpenShell | 0.1.4 | 0.1.4 |

## Files changed in Crane

- `.github/workflows/fullsend.yaml`: update the reusable-dispatch commit pin
  and scaffold-version comment.
- `.github/workflows/prioritize.yml`: update the reusable-prioritize commit
  pin and scaffold-version comment.
- `.fullsend/config.yaml`: update all six fleet harness URLs and recompute
  their SHA-256 integrity hashes. Preserve the role-specific model settings
  and review policy prepared earlier in this session.
- `docs/development/fullsend_setup.md`: document the release, mixed runtimes,
  explicit model assignments, new native Sonnet default, and validation status.
- `docs/development/fullsend.md`: align the retro instructions with its
  request-only configuration.

The v0.57.0 and v0.57.1 shim templates, manual prioritize callers, and the two
reusable workflow files compare byte-for-byte equal. Their caller interface
does not require a migration. Crane retains its repository guards, `VERTEX_*`
variable mappings, selected secret forwarding, and `pull_request` event shim.

The fleet harness changes update their pinned image digests. Crane receives
those changes through the harness URLs; it has no separate local image pin.

| Inherited image | New digest |
| --- | --- |
| `ghcr.io/fullsend-ai/fullsend-code` | `sha256:775239892a0a00575d70dd816cd84756b88f2bf919105edf9241ecf665e359d4` |
| `ghcr.io/fullsend-ai/fullsend-sandbox` | `sha256:0cf64e79147c6c75f56ae7593f96d416e8c8f1b8bbe2aaa58a056ffb78dcf41b` |

## Release changes relevant to Crane

### Claude Code now supports per-persona configuration

Version 0.57.1 adds support for `agents[].subagents` on Claude Code. The
earlier comparison's statement that this map does not configure Claude
personas applies to v0.57.0, not to the upgraded release.

The new support registers named personas and routes dispatch through
`subagent_type`. Its allowed model routes differ from pi, and it does not
make arbitrary Gemini or GPT models available inside Claude Code. Crane's
mixed Claude/Gemini review therefore remains on pi. No runtime switch back
to Claude is required by this upgrade.

### Native Sonnet defaults change

The fleet environment now sets
`ANTHROPIC_DEFAULT_SONNET_MODEL=claude-sonnet-5-5`, replacing Sonnet 4.6.
This affects native Claude children that use that alias. Crane's explicit
Sonnet 4.6 parent settings and pi-persona overrides remain explicit.
Sonnet 5.5 already passed the earlier standalone WIF inference check.

### Updated pi sandbox

The new image contains pi 1.6.0, including HTTP-client security fixes and
Gemini 4 Vertex catalog additions. This does not require changing Crane's
selected Gemini 3.8 Flash model, and catalog support does not establish
project-level model access.

The release also repairs publication of the GitLab runner image. That defect
did not affect Crane's GitHub-hosted installation. GitLab Vault/scaffold and
Codex guidance changes require no Crane configuration changes here.

## Checks performed

- Downloaded Fullsend v0.57.1 and actionlint v1.7.12 release binaries and
  checked their archives against the published checksum files.
- Computed the six harness integrity hashes from fleet v0.57.1.
- Ran Fullsend v0.57.1 lint against the actual updated Crane `.fullsend`
  directory. All six sources resolved, with zero errors and 15 warnings
  from inherited environment/host-file precedence and deprecated fields.
- Ran actionlint on the Fullsend, prioritize, and Vertex smoke-test workflows.
  All passed.

## Deployment and remaining live checks

The upgrade needs the normal configuration/workflow PR and merge into the
trusted branch. The existing Apps, WIF provider, and repository variables do
not need replacement for this patch release. Local Fullsend users should use
the v0.57.1 CLI for subsequent lint and setup operations.

After deployment, verify a triage run and a representative pi review, inspect
served parent and child models, and validate Gemini 3.8 Flash access through
the selected project and runtime. Exercise request-only prioritize and retro
when validating those agents. The existing standalone Vertex smoke-test
workflow only invokes Claude models and cannot establish Gemini access.
Long-running credential refresh remains a separate live validation item.

## Sources

- [Fullsend v0.57.1 release](https://github.com/fullsend-ai/fullsend/releases/tag/v0.57.1)
- [Fleet v0.57.1 release](https://github.com/fullsend-ai/agents/releases/tag/v0.57.1)
- [Claude persona routing in v0.57.1](https://github.com/fullsend-ai/fullsend/blob/d11de3ea0dde5aa652110b6716c19e000c426df7/docs/runtimes/claude.md#per-persona-models)
- [Fleet native Sonnet pin](https://github.com/fullsend-ai/agents/blob/ea29de9bb8b1729b04c0597b48a5c7aae62deb71/env/gcp-vertex.env)
- [Earlier model-role comparison](FULLSEND_CRANE_MODEL_ROLES_COMPARISON_2026-11-24.md)
