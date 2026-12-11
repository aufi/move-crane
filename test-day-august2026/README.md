# Test Day — crane v0.11 (August 2026)

Test day for the [migtools/crane](https://github.com/migtools/crane) migration
tool. Crane sources are available locally via the `./crane-sources` symlink.

## Objectives

1. **Stateful application migration** (primary) — migrate a stateful WordPress
   app between two OpenShift clusters, including persistent volume data.
2. **BuildConfig → Shipwright conversion** (secondary, **done**) — via
   [crane-plugin-buildconfig-to-shipwright](https://github.com/migtools/crane-plugin-buildconfig-to-shipwright).
   A source BuildConfig was converted and its BuildRun built + pushed an image on
   the target (see findings 06–07).

## Process

- Claude-assisted setup, documentation and help.
- Manual interaction with the `crane` CLI must remain possible and be tested
  (scripts document the exact commands, they don't hide them).

## Tested crane build (alpha, from `$PATH`)

| Component | Version |
| :-- | :-- |
| Binary | `/home/XXX/.local/bin/crane` |
| crane | `v0.11.0-alpha.1` (SHA `fe0fa07f3391ddec7a076527f727f5e2a6f853ff`) |
| crane-lib | `v0.0.10` |
| kustomize | `v5.8.1` |

## Clusters

| Role | API server | Login |
| :-- | :-- | :-- |
| Source | `https://api.octl-mman-fdfa814-220.mg.XXXX:6443` | `oc login --server=<src> -u kubeadmin -p XXXX --insecure-skip-tls-verify=true` |
| Target | `https://api.octl-mman-4dfb891-219.mg.XXXX:6443` | `oc login --server=<tgt> -u kubeadmin -p XXXX --insecure-skip-tls-verify=true` |

Sessions are stored in separate kubeconfigs by `scripts/02-login-clusters.sh`:
`kubeconfig-src` and `kubeconfig-tgt`.

For non-OpenShift source or target clusters, see
[`REGISTRY_REDHAT_IO_EXTERNAL_CLUSTER_SETUP.md`](REGISTRY_REDHAT_IO_EXTERNAL_CLUSTER_SETUP.md)
to grant migration pods access to the downstream transfer image.

### Local Minikube -> CRC setup

The local test topology uses Minikube as the source and CRC OpenShift as the
target. After both clusters are running and their contexts are present in the
default kubectl configuration, generate the isolated test-day kubeconfigs with:

```bash
scripts/00-prepare-local-clusters.sh
```

It uses contexts `minikube` and `crc-admin` by default, writes the ignored
`kubeconfig-src` and `kubeconfig-tgt` files, and creates `kubeconfig-merged`
with contexts `src` and `tgt` for `transfer-pvc`. Override either context with
`SRC_CONTEXT` or `TGT_CONTEXT`.

CRC's default storage class is `crc-csi-hostpath-provisioner`; this is the
default in the PVC-transfer scripts. Do not use the direct transfer script
(`07-transfer-pvc.sh`) with this local topology: CRC maps
`*.apps-crc.testing` to the host's `127.0.0.1`, which is not reachable from the
Minikube VM. Use indirect S3-compatible transfer instead:

```bash
TRANSFER_SCRIPT=11-transfer-pvc-indirect.sh CLOUD_BUCKET=<bucket> \
  CRANE_BIN=mta-ops scripts/10-run-full-migration.sh
```

The local, ignored `rclone.conf` must contain the `remote` profile. Set
`DEST_STORAGE_CLASS` when targeting another cluster.

The MTA transfer image is entitled content from `registry.redhat.io`. If the
source cluster cannot pull it, use `SOURCE_IMAGE` and `DESTINATION_IMAGE` to
override the transfer runtime for an E2E test while retaining script 30's check
of the downstream default image.

When transformed PVC manifests are retained, map their source storage class to
the class used by `transfer-pvc`, for example:

```bash
PVC_STORAGE_CLASS_MAP=standard:crc-csi-hostpath-provisioner \
  CRANE_BIN=mta-ops scripts/05-crane-export-transform-apply.sh
```

Minikube does not provide the OpenShift `BuildConfig` API. To verify the embedded
`BuildConfigToBuildsPlugin`, create an export fixture from the stored manifest
instead, then transform it with the downstream binary:

```bash
CRANE_BIN=mta-ops SKIP_PLUGIN_BUILD=true LOCAL_INPUT=true \
  WORK_SUFFIX=-bc-mta-local scripts/22-crane-buildconfig-convert.sh
```

This produces `output-bc-mta-local/output.yaml`. To verify that the converted
Shipwright Build can build and push on CRC, ensure the operators and strategies
are installed, then run the BuildRun scenario:

```bash
scripts/20-install-openshift-builds-operator.sh
WORK_SUFFIX=-bc-mta-local scripts/23-apply-shipwright-target.sh
```

To use CRC as both the OpenShift BuildConfig source and Shipwright target, pass
the target kubeconfig as `KUBECONFIG_SRC` to steps 21 and 22:

```bash
NAMESPACE=bc-mta-crc KUBECONFIG_SRC=kubeconfig-tgt scripts/21-deploy-buildconfig-src.sh
NAMESPACE=bc-mta-crc KUBECONFIG_SRC=kubeconfig-tgt CRANE_BIN=mta-ops \
  SKIP_PLUGIN_BUILD=true WORK_SUFFIX=-bc-mta-crc scripts/22-crane-buildconfig-convert.sh
NAMESPACE=bc-mta-crc WORK_SUFFIX=-bc-mta-crc scripts/23-apply-shipwright-target.sh
```

Step 21 disables source BuildConfig triggers by default. This prevents the
legacy OpenShift build from racing the Shipwright BuildRun and overwriting its
target ImageStreamTag. Set `DISABLE_TRIGGERS=false` only when trigger conversion
warnings are explicitly under test.

## Test application

Stateful WordPress (MySQL + WordPress/NGINX, two PVCs, Secret, ConfigMap, install
Job) from
[aufi/kubectl-migrate](https://github.com/aufi/kubectl-migrate/tree/main/sample-resources/wordpress).
Manifests are saved locally under `test-app/wordpress/` (with an OpenShift
compatibility fix — see findings).

## Layout

```
scripts/     numbered, idempotent verification scripts (run in order)
test-app/    locally saved test application manifests (wordpress + buildconfig)
findings/    documented issues discovered during the test day
shipwright/  vendored ClusterBuildStrategies for the target (objective 2)
export/       crane export output               (generated)
transform/    crane transform output            (generated)
output/       crane apply output                (generated)
export-bc/    crane export (BuildConfig)        (generated)
transform-bc/ crane transform (plugin)          (generated)
output-bc/    crane apply (Shipwright Build)     (generated)
plugins/      built crane plugin binary          (generated)
```

## Scripts

| # | Script | Purpose |
| :-- | :-- | :-- |
| 00 | `scripts/00-prepare-local-clusters.sh` | Create test kubeconfigs from local Minikube and CRC contexts |
| 01 | `scripts/01-check-versions.sh` | Verify crane build and companion tools |
| 02 | `scripts/02-login-clusters.sh` | Log in to both clusters (separate kubeconfigs) |
| 03 | `scripts/03-deploy-app-src.sh` | Deploy WordPress to the source cluster |
| 04 | `scripts/04-validate-app.sh` | Validate a WordPress instance (HTTP 200 + seed id) |
| 05 | `scripts/05-crane-export-transform-apply.sh` | Non-destructive crane pipeline (export → transform → apply) |
| 06 | `scripts/06-merge-kubeconfig.sh` | Merge src+tgt into one kubeconfig (contexts `src`/`tgt`) for `transfer-pvc` |
| 07 | `scripts/07-transfer-pvc.sh` | Scale down source, transfer both PVCs to target (`RUNS=2` times + compares each run) |
| 08 | `scripts/08-apply-target.sh` | Apply crane output to the target cluster |
| 09 | `scripts/09-cleanup-target.sh` | Delete the app namespace on the target (clean slate) |
| 10 | `scripts/10-run-full-migration.sh` | Orchestrate the whole migration end to end (steps 0→5) with a full transcript |
| 11 | `scripts/11-transfer-pvc-indirect.sh` | PVC transfer via S3 cloud storage (indirect); drop-in for step 07 (`RUNS`, `KEEP_CLOUD_DATA` for incremental re-run timing) |
| — | *BuildConfig → Shipwright (objective 2)* | |
| 20 | `scripts/20-install-openshift-builds-operator.sh` | Install OpenShift Pipelines + Builds operators (Shipwright) + ClusterBuildStrategies on the target |
| 21 | `scripts/21-deploy-buildconfig-src.sh` | Deploy the sample S2I BuildConfig to the source |
| 22 | `scripts/22-crane-buildconfig-convert.sh` | `crane export --include-gk` → `transform BuildConfigToBuildsPlugin` → `apply` |
| 23 | `scripts/23-apply-shipwright-target.sh` | Apply the converted Build to the target, run a BuildRun, verify the pushed image |
| — | *Downstream binary (mta-ops)* | |
| 30 | `scripts/30-check-downstream-binary.sh` | Assert the downstream binary contract: command surface, embedded plugins (Kubernetes/OpenShift/BuildConfigToBuilds), non-quay.io transfer image (`CRANE_BIN=<bin>`) |
| 31 | `scripts/31-test-stunnel-pvc-name.sh` | Check the stunnel naming regression (MTA-8259) with Crane v0.11.0/v0.11.1 or mta-ops |

## Stunnel naming regression (MTA-8259)

[MTA-8259](https://redhat.atlassian.net/browse/MTA-8259) reports that a direct
transfer to `persistence-rotation-test-2-urdmjod-nyi-server-0` fails on v0.11.0.
The truncated server ConfigMap name ends in `-`, so Kubernetes rejects
`metadata.name` before rsync starts. Crane v0.11.1 includes the fix in
[PR #1148](https://github.com/migtools/crane/pull/1148).

Run on a Minikube profile with a working `nginx` IngressClass, TLS passthrough
(`--enable-ssl-passthrough` on the ingress-nginx controller), and a `standard`
StorageClass. The transfer pods must be able to resolve and reach the ingress
on port 443. The script defaults to `<minikube-ip>.nip.io`; set `SUBDOMAIN` if
your ingress uses a different DNS suffix. The script uses Bash, kubectl, jq,
and GNU coreutils.

```bash
bash test-day-august2026/scripts/31-test-stunnel-pvc-name.sh \
  /path/to/v0.11.0/crane_linux_amd64 /path/to/v0.11.1/crane_linux_amd64
```

The test uses one cluster with separate temporary namespaces. It checks that
v0.11.0 rejects the exact ConfigMap name from the report, then runs two transfers
with v0.11.1: one to the reported long name and one from that name to a short
name to cover the client TLS Secret. Both fixed cases must report rsync exit
code `0` and return the seeded marker from the destination PVC. The script
deletes its namespaces and prints the directory containing the logs and reports.
All three checks passed on Minikube Kubernetes v1.35.1 with the published Linux
amd64 release binaries.

To run both transfer cases against a downstream build:

```bash
bash test-day-august2026/scripts/31-test-stunnel-pvc-name.sh \
  --mta-ops /path/to/mta-ops_linux_amd64
```

Both passed with mta-ops 8.3.5 (`e73a50e`) on Minikube Kubernetes v1.35.1.
The test uses `quay.io/konveyor/rsync-transfer:latest` for both ends unless
`TRANSFER_IMAGE` is set.
See the [test report](scripts/31-test-stunnel-pvc-name-report.md) for the
results for each build and the paths to the logs.

## Findings

| # | Finding |
| :-- | :-- |
| 01 | [`findings/01-nginx-scc-openshift.md`](findings/01-nginx-scc-openshift.md) — nginx sidecar crashes under OpenShift restricted SCC; fixed in the manifests (Option 2) |
| 02 | [`findings/02-pvc-whiteout-transfer-pvc.md`](findings/02-pvc-whiteout-transfer-pvc.md) — PVCs are whiteouted by transform; state migrates via `transfer-pvc`, with ordering/consistency implications |
| 03 | [`findings/03-transform-observations.md`](findings/03-transform-observations.md) — Jobs suspended in output (good); OpenShift-managed objects included (harmless noise); end-to-end result |
| 04 | [`findings/04-minor-considerations.md`](findings/04-minor-considerations.md) — nice-to-have (non-blocking): noisy controller-runtime stack trace; `transfer-pvc` needs a merged kubeconfig |
| 05 | [`findings/05-indirect-transfer-cloud-storage.md`](findings/05-indirect-transfer-cloud-storage.md) — indirect PVC transfer via S3 cloud storage (incl. `--encrypt`): setup, result, credentials/cleanup considerations |
| 06 | [`findings/06-openshift-builds-operator-setup.md`](findings/06-openshift-builds-operator-setup.md) — preparing the OpenShift target for Shipwright: Tekton prerequisite + install order, downstream operator ships no ClusterBuildStrategies |
| 07 | [`findings/07-buildconfig-to-shipwright-conversion.md`](findings/07-buildconfig-to-shipwright-conversion.md) — BuildConfig → Shipwright end to end: crane v0.11 alpha drives the plugin, `--include-gk` scoping, BuildRun builds + pushes (S2I **and** Docker/buildah), `oc get build` naming clash |
| 08 | [`findings/08-transfer-pvc-incremental-timing.md`](findings/08-transfer-pvc-incremental-timing.md) — `transfer-pvc` re-run is incremental: second run is faster (direct + indirect); `--keep-cloud-data` makes the indirect upload incremental too (~2×) |
| 09 | [`findings/09-downstream-binary-check.md`](findings/09-downstream-binary-check.md) — run the same flow against a downstream binary via `CRANE_BIN`; separate contract check (commands, embedded plugins, non-quay.io transfer image) — validated against crane as the documented upstream/downstream diff |
| 10 | [`findings/10-mta-ops-minikube-crc.md`](findings/10-mta-ops-minikube-crc.md) — mta-ops 8.3.0 Minikube → CRC WordPress migration: E2E result, incremental transfer timing, local topology constraints, PVC output behavior |
| 11 | [`findings/11-mta-ops-buildconfig-to-builds-crc.md`](findings/11-mta-ops-buildconfig-to-builds-crc.md) — mta-ops 8.3.0 BuildConfigToBuilds conversion and BuildRun on one CRC cluster |

## Result

End-to-end stateful WordPress migration **succeeded** (v0.11.0-alpha.1). The exact
sample-post seed `#11428` created on the source is served by the target after
migration, confirming both the MySQL database and WordPress files transferred
intact. Verified with all three PVC-transfer paths — **direct** (rsync over
route), **indirect** (S3 cloud storage), and **indirect + `--encrypt`**
(client-side encryption) — each ending with the same `#11428` on the target.

**BuildConfig → Shipwright (objective 2) also succeeded.** Source `BuildConfig`s
were converted with `crane transform BuildConfigPlugin` (driven by the same
v0.11.0-alpha.1 build), applied to the target, and their BuildRuns built and
pushed images whose digests matched the resulting ImageStreamTags. Verified for
**both** strategies — **S2I** (nodejs → source-to-image) and **Docker/buildah**
(ruby-hello-world → buildah-shipwright-managed-push, needing a privileged SCC and
an annotated internal-registry push secret) — see findings 06–07.

## Reproducing the migration (full transcript)

`scripts/10-run-full-migration.sh` runs the whole flow (ensure/validate source →
export/transform/apply → merge kubeconfig → transfer-pvc → apply target →
validate target) and echoes every command it runs. To capture a verbatim
terminal transcript:

```bash
# clean slate on the target first
scripts/09-cleanup-target.sh

# with the `script` utility (true typescript), if installed:
script -q -e -c scripts/10-run-full-migration.sh runs/migration-$(date +%Y%m%d-%H%M%S).log

# or plain tee (this repo's fallback — script utility not present here):
set -o pipefail
scripts/10-run-full-migration.sh 2>&1 | tee runs/migration-$(date +%Y%m%d-%H%M%S).log
```

To run the same migration with **indirect transfer via S3 cloud storage**, point
the orchestrator at the indirect transfer step and provide a bucket (needs a
local `rclone.conf` with an `[remote]` S3 profile — keep it out of version
control):

```bash
scripts/09-cleanup-target.sh
rclone --config rclone.conf mkdir remote:<bucket>   # once
set -o pipefail
TRANSFER_SCRIPT=11-transfer-pvc-indirect.sh CLOUD_BUCKET=<bucket> \
  scripts/10-run-full-migration.sh 2>&1 | tee runs/migration-indirect-$(date +%Y%m%d-%H%M%S).log
```

Add `ENCRYPT=true` for client-side encryption of the staged data (crane's
`--encrypt`):

```bash
TRANSFER_SCRIPT=11-transfer-pvc-indirect.sh CLOUD_BUCKET=<bucket> ENCRYPT=true \
  scripts/10-run-full-migration.sh 2>&1 | tee runs/migration-indirect-encrypt-$(date +%Y%m%d-%H%M%S).log
```

Transcripts are stored under `runs/`:

- `runs/migration-<ts>.log` — raw transcript (includes the rsync progress bar's
  ANSI control codes).
- `runs/migration-<ts>.clean.log` — same run with ANSI codes and repeated
  progress lines stripped, for readable review.

## Downstream binary (mta-ops)

The same flow can run against a downstream build instead of upstream `crane`. Every
crane-invoking script honors `CRANE_BIN` (default `crane`):

```bash
CRANE_BIN=mta-ops scripts/10-run-full-migration.sh   # whole migration, downstream binary
```

A **separate** check, `scripts/30-check-downstream-binary.sh`, asserts the
downstream-specific contract (it does not migrate data): only
`export/transform/apply/validate/transfer-pvc` commands (no
`plugin-manager/convert/skopeo-sync-gen/tunnel-api`); embedded transform plugins
`Kubernetes` + `OpenShift` + `BuildConfigToBuilds` (the conversion plugin is
embedded, not added externally); and a `transfer-pvc` default image **not** on `quay.io` (echoed to the
log). Run against crane it reports `RESULT: FAIL`, spelling out the exact
upstream/downstream diff mta-ops must close — see finding 09.

## Migration workflow (crane)

1. `crane export -n wordpress` (source) → `export/`
2. `crane transform` → `transform/`
3. `crane apply` → `output/output.yaml`
4. Deploy `output/output.yaml` to the target cluster
5. `crane transfer-pvc` — migrate both PVCs (mysql + wordpress) source → target
6. Validate the app on the target (sample post seed id must match the source)
