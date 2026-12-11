# MTA-8259 stunnel PVC naming regression

**Result:** Crane v0.11.0 reproduced [MTA-8259](https://redhat.atlassian.net/browse/MTA-8259). Crane v0.11.1 and the tested mta-ops 8.3.5 build passed both transfer cases. The upstream fix shipped in [Crane PR #1148](https://github.com/migtools/crane/pull/1148).

## Test setup

- Minikube with Kubernetes v1.35.1. Source and destination PVCs were in separate temporary namespaces on the same cluster, using the `standard` StorageClass.
- Direct `transfer-pvc` through `nginx-ingress`, with TLS passthrough enabled for the run and `--verify` on each transfer.
- Both transfer ends used `quay.io/konveyor/rsync-transfer:latest`. The downstream default Red Hat image was not exercised because the registry required authentication.
- The test wrote a marker file to the source PVC. A passing transfer required CLI exit code `0`, rsync exit code `0` in the JSON report, and the exact marker read from the destination PVC.

## Results

The long PVC name in both cases was `persistence-rotation-test-2-urdmjod-nyi-server-0`.

| Binary | PVC name mapping | Result |
| --- | --- | --- |
| Crane v0.11.0 (`8844161`) | `smoke-data` → long name | Reproduced the issue in phase 5, during stunnel setup before rsync. Kubernetes rejected ConfigMap `stunnel-config-server-persistence-rotation-test-2-urdmjod-nyi-` because its name ended in `-`. |
| Crane v0.11.1 (`086213e`) | `smoke-data` → long name | Passed. The destination marker matched. |
| Crane v0.11.1 (`086213e`) | Long name → `renamed-pvc` | Passed. The destination marker matched, exercising the client TLS Secret name used when the PVC is renamed. |
| mta-ops 8.3.5 (`e73a50e`) | `smoke-data` → long name | Passed in 49 s. The destination marker matched. |
| mta-ops 8.3.5 (`e73a50e`) | Long name → `renamed-pvc` | Passed in 60 s. The destination marker matched, exercising the client TLS Secret rename path. |

The test namespaces were deleted and the original ingress-nginx settings restored. Minikube was left running.

## Reproduce and inspect

Run [31-test-stunnel-pvc-name.sh](31-test-stunnel-pvc-name.sh) with the two upstream release binaries, or use `--mta-ops` to run both transfer cases against a downstream binary. See the [Minikube prerequisites and commands](../README.md#stunnel-naming-regression-mta-8259).

Local artifacts from these runs:

- Crane comparison: `/tmp/opencode/mta-8259.fjrgdG/`, including `old-long-dest.log` with the exact Kubernetes validation error.
- mta-ops 8.3.5: `/tmp/opencode/mta-8259.VORwbB/`, including `fixed-long-dest.log`, `fixed-long-source.log`, and their corresponding JSON transfer reports.
