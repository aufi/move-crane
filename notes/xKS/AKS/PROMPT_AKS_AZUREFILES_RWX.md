# Implementation prompt: AKS Azure Files RWX test app

Implement a runnable Ansible role named `aks-azurefiles-rwx` in [`migtools/k8s-apps-deployer`](https://github.com/migtools/k8s-apps-deployer) for [Crane #1138](https://github.com/migtools/crane/issues/1138). The role should prove that two application replicas on different AKS nodes can read and write the same Azure Files SMB share through one `ReadWriteMany` PVC. It should provide a deterministic data set for a later AKS-to-OpenShift PVC migration test.

## Starting points

- Inspect [PR #21](https://github.com/migtools/k8s-apps-deployer/pull/21) and existing PVC roles in the deployer for deploy, validate, and cleanup conventions. Keep this fixture independent of the AKS Store Demo.
- Use [Microsoft's Azure Files CSI documentation](https://learn.microsoft.com/en-us/azure/aks/create-volume-azure-files) for storage classes, SMB provisioning, and mount options. [AKS-13 in the migration plan](https://github.com/aufi/move-crane/blob/main/notes/xKS/AKS.md#validation-backlog) describes the expected RWX target behavior.

## Implement

1. Use a configurable existing StorageClass, defaulting to `azurefile-csi`. Require that it uses `file.csi.azure.com` and is configured for SMB. An omitted protocol is valid if the driver's default is SMB. Request one dynamically provisioned `Filesystem` PVC with `ReadWriteMany`. Do not create a cluster-wide StorageClass or install the CSI driver from the role. Do not silently fall back to the default cluster StorageClass or `emptyDir`.
2. Deploy two non-root replicas of a small app using the same claim and mount path. Give each replica a stable identifier, for example by using a StatefulSet with a shared PVC declared at pod level rather than one claim per replica. Require scheduling on distinct Linux nodes using pod anti-affinity on `kubernetes.io/hostname`. Confirm placement in validation. If the source cannot schedule two eligible nodes, report that prerequisite instead of accepting same-node placement.
3. Have each replica write its own file with known contents and read the other replica's file. Expose the operation through the application or use the role's validation tooling to execute it as the application user. Use a pinned image and avoid requiring privileged containers or a root init container. Document any source UID/GID and mount-option assumptions. On SMB, validate permissions as observed by the workload; they may be mapped at mount time.
4. Provide independent deploy and validate operations. Make data seeding repeatable and separate it from verification: after a controlled pod recreation, verify the previous files before any process writes or repairs them. Provide explicit cleanup and document what PVC deletion does under the StorageClass reclaim policy. Keep the source claim available for later export and transfer until cleanup is explicitly requested.

## Accept when

- The source PVC is `Bound` and the backing PV uses `file.csi.azure.com`. Both replicas use that same claim and run on different nodes. Each replica can read back both expected files, including the one written by its peer.
- A controlled pod recreation leaves both original files intact. A read-only verification step compares their expected checksums before testing a new write as the application user. A failure to provision, mount, write, or schedule the replicas should surface as a failed or blocked test with the relevant reason.
- The role README records the tested AKS profile and StorageClass, workload mount and permission assumptions, how to seed and validate the fixture, and the cleanup behavior. If a live AKS cluster is unavailable, run the applicable repository checks and record that the storage behavior has not been verified.
- Provide sanitized workload and PVC manifests, the expected checksums, and source storage information sufficient to choose a target class. Keep source PV details as evidence only. Do not include Azure storage keys, generated credentials, or live Secret contents.
- Document the OpenShift expectation: map the claim to a compatible target RWX filesystem class, provision a separate target volume, transfer data with source writers stopped for the final copy, then verify the original checksums and new writes from both replicas under the target's normal Security Context Constraints. Do not carry over the source Azure volume handle or assume the target has the Azure Files driver. Full transfer and Crane transformation implementation are out of scope for this role.
