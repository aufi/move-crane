# Minikube E2E access for Fullsend in `migtools/crane`

Let a maintainer request live Kubernetes verification by adding `e2e-minikube`
to a Crane issue and commenting `/fs-code`. The normal Fullsend coder job
starts two disposable minikube clusters on its GitHub-hosted runner. The coder
sandbox gets HTTPS access to both APIs. It can build Crane, create fixtures,
run a focused Ginkgo spec, and publish the resulting code through the existing
Fullsend validation and PR flow.

## 1. Extend Crane's existing coder harness

Keep the repository's Fullsend dispatcher, GitHub App identity, inference
configuration, and `code` agent settings. As of December 3, 2026, Crane pins
[Fullsend v0.57.1][dispatch] on `ubuntu-24.04` with OpenShell 0.1.4 and runs its
coder on Claude. Use a supported Fullsend and OpenShell pair with `base:`
composition, runner pre-scripts,
`host_files`, and the `host.openshell.internal` endpoint. Check the exact
upstream pins when implementing this. Cluster access does not require a model
or provider migration.

In [`.fullsend/config.yaml`][config], change only the `code` agent's `source`
to `harness/code-minikube.yaml`. Use its current pinned source URL, including
the SHA-256, as the new harness's `base:`. Keep the inherited image, model and
provider wiring, validation loop, and post-script. At the time of writing, the
[upstream code harness][code-base] already declares `package-registries`.
Keep that provider so `go` can reach `proxy.golang.org`, `sum.golang.org`, and
the module archive host `storage.googleapis.com`.

Add the following fields to the local harness alongside `base:`. Paths such
as `e2e/pre-code.sh` resolve from `.fullsend/`.

```yaml
pre_script: e2e/pre-code.sh
policy: e2e/policy.yaml
host_files:
  - src: ${RUNNER_TEMP}/crane-e2e/kubectl
    dest: /sandbox/workspace/bin/kubectl
    optional: true
  - src: ${RUNNER_TEMP}/crane-e2e/kubeconfig.json
    dest: /sandbox/workspace/minikube-kubeconfig.json
    optional: true
  - src: ${RUNNER_TEMP}/crane-e2e/minikube.env
    dest: /sandbox/workspace/.env.d/crane-minikube.env
    optional: true
```

The files are optional for ordinary coder runs, which never provision them.
For an authorized E2E run, the pre-script must finish staging all three files
before it returns. Abort on any setup error. Keep the runner script executable
and require review for changes to it, the harness, and the policy.

## 2. Gate cluster access and start minikube in the coder job

Create the repository label `e2e-minikube`. In `.fullsend/e2e/pre-code.sh`, run
the pinned fleet pre-script first. Vendor the script or fetch it from the same
agents commit as `base:` and verify its SHA-256 before executing it. Preserve
nonzero exits and the [`skipped=true` pre-script result][prescript] so a task
the fleet declines does not provision clusters.

Provision only for a newly created GitHub issue comment whose first command is
`/fs-code`. Use GitHub's event payload to confirm it is an issue, not a PR, and
that the issue had `e2e-minikube` when the comment was made. Recheck the label
via the GitHub API and verify that the human commenter has repository write
access. The [collaborator permission endpoint][permission] reports `write` in
`.permission` for an ordinary writer. The boolean `user.permissions.push` is a
different field. Triage output, a bot comment, or an automatic `ready-to-code`
event must not grant cluster access. Require a disposable GitHub-hosted runner
for this mode.

Use Crane's existing [`setup-minikube-same-network.sh`][setup] through
`make setup-minikube-same-network`. Install pinned, checksum-verified `minikube`
and `kubectl` on the runner, then start the `src` and `tgt` Docker profiles on
the same network. Set resource limits and Kubernetes versions explicitly. For
a lightweight scenario, start with two CPUs and 4 GiB of memory per profile. Use
the scenario's requirements to decide whether to enable OLM and other
dependencies; ordinary Kubernetes API tests do not need OLM. The script runs
inside the existing coder job, so both clusters are still running when
Fullsend creates the sandbox.

## 3. Stage credentials and the OpenShell policy

Create `$RUNNER_TEMP/crane-e2e` with mode `0700`. Stage the checked `kubectl`
binary there. On each cluster, create a dedicated service account in a
reserved namespace and bind it to `cluster-admin` for the full-access E2E
mode. Request a separate 50-minute token with `kubectl create token` on each
cluster. That role grants cluster-wide writes, so issue it only for the two
disposable clusters owned by this job. Do not copy a developer's kubeconfig or
the runner's minikube admin credentials. Keep tokens out of logs and artifacts.

Generate a kubeconfig with `src` and `tgt` contexts and one credential per
cluster. For each cluster:

1. Read the runner-side API mapping with `docker port <profile> 8443/tcp`.
   Require a binding on `127.0.0.1`. Use its actual host port, which Docker
   assigns at runtime.
2. Set `server` to `https://host.openshell.internal:<port>`. Use the cluster's
   embedded `certificate-authority-data` and the TLS server name from the
   certificate for the runner endpoint. With the current loopback setup,
   `tls-server-name` is `127.0.0.1`. Keep TLS verification enabled.
3. Check that the new identity can reach its API from the runner using the
   loopback mapping before passing the kubeconfig into the sandbox.

Use `.fullsend/e2e/policy.yaml` as the repository-local base policy, matching
the fleet's filesystem and process settings. Only after authorized
provisioning, replace the runner job's local copy with the generated E2E
policy. Add one endpoint for each host port. Use `host.openshell.internal`,
`protocol: tcp`, and `tls: skip` for TLS passthrough. The client still validates
the Kubernetes certificate. Allow the staged `/sandbox/workspace/bin/kubectl`
and the API clients `**/crane`, `**/tier0.test`, and `**/tier1.test` for these
endpoints. Keep the inherited provider profiles for GitHub, inference, and
package downloads. Do not add a wildcard network destination.

Set `landlock.compatibility: hard_requirement` in the generated admin policy.
OpenShell must refuse to start the admin sandbox if it cannot enforce the
filesystem rules. Setting the field only in the checked-in base policy is
insufficient because the pre-script replaces that file for the E2E run.

Write `$RUNNER_TEMP/crane-e2e/minikube.env` with explicit exports so Fullsend's
launcher passes the values to the agent process and its child commands:

```bash
export KUBECONFIG=/sandbox/workspace/minikube-kubeconfig.json
export CRANE_E2E_ACCESS=minikube-cluster-admin
```

Keep the file handoff in `host_files`. Do not use a repository secret to store
this kubeconfig. Run live checks early in the session; a 50-minute token can
expire before a long coder run or a later iteration completes. The job's
runner is discarded when the job ends. Within the run, tests must clean up
their own namespaces and fixtures so later iterations start cleanly.

## 4. Teach the coder to run the focused test

Extend Crane's [existing E2E skill][skill]. Put the canonical skill at
`.agents/skills/crane-e2e-tests/SKILL.md` for Fullsend discovery. Preserve
Claude Code discovery with `.claude/skills` pointing to `.agents/skills`,
keeping any other repository skills in the shared directory.

When `CRANE_E2E_ACCESS=minikube-cluster-admin`, instruct the coder to read
the current `KUBECONFIG`, use explicit `src` and `tgt` contexts, and check the
API needed by the scenario before editing. Build from the candidate checkout
and keep the binary basename `crane`, which the policy matches. For a spec
without additional tools or plugins, use:

```bash
go build -o /tmp/crane .
go test -count=1 -v ./e2e-tests/tests/tier0 -run '^TestE2E$' -args \
  --ginkgo.focus='<unique spec description>' \
  --crane-bin=/tmp/crane --source-context=src --target-context=tgt --verbose-logs
```

Set the tier and focus for the actual spec. A source-only export spec does not
need to exercise `tgt`. Provide explicit binaries, flags, or restricted
identities for scenarios that need them. `cluster-admin` contexts do not stand
in for the separate non-admin identities used by RBAC scenarios. When the
access marker is absent, use the repository's normal cluster-free checks and
report that the live spec did not run.

## 5. Use the production flow

For a live E2E task, put the expected Kubernetes behavior and test scope in
the issue. Add `e2e-minikube`, then have a writer comment `/fs-code`. The PR
test plan should record the tested commit, exact focused command, Ginkgo
executed and passed counts, and any infrastructure or test failure. Treat a
successful Fullsend job, a compile-only check, or an empty Ginkgo selection
as insufficient evidence that the live test passed. Keep the existing Crane
PR E2E checks as the merge gate for the published change.

[config]: https://github.com/migtools/crane/blob/main/.fullsend/config.yaml
[dispatch]: https://github.com/migtools/crane/blob/main/.github/workflows/fullsend.yaml
[code-base]: https://github.com/fullsend-ai/agents/blob/ea29de9bb8b1729b04c0597b48a5c7aae62deb71/harness/code.yaml
[prescript]: https://github.com/fullsend-ai/fullsend/blob/v0.58.0/docs/normative/prescript-output/v1/README.md
[permission]: https://docs.github.com/en/rest/collaborators/collaborators#get-repository-permissions-for-a-user
[setup]: https://github.com/migtools/crane/blob/main/hack/setup-minikube-same-network.sh
[skill]: https://github.com/migtools/crane/blob/main/.claude/skills/crane-e2e-tests/SKILL.md
