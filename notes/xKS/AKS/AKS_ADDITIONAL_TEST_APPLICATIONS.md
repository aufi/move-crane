# Additional AKS test applications

Candidate workloads for [Crane #1138](https://github.com/migtools/crane/issues/1138). Each one isolates an AKS integration and defines an observable result for a later OpenShift migration test. These are proposals, not live validation results.

See [workload coverage gaps](AKS_TO_OPENSHIFT_WORKLOAD_COVERAGE.md) for the prioritized follow-up scenarios and the expected migration outcomes.

## What the existing work covers

- [AKS Store Demo, PR #21](https://github.com/migtools/k8s-apps-deployer/pull/21) exercises an internal Azure Load Balancer and validates an order through to the database. It does not use PVCs.
- [`aks-cilium-orders`](PROMPT_AKS_CILIUM_ORDERS.md) is a planned test of allow and deny behavior with a namespaced `CiliumNetworkPolicy`.
- [`aks-azurefiles-rwx`](PROMPT_AKS_AZUREFILES_RWX.md) is a planned test of cross-node shared storage on Azure Files SMB.
- [WordPress on AKS](../wordpress-aks/README.md) already provides an Azure Disk RWO workload. Reuse it for disk tests unless a new case needs a different fixture, such as testing an Azure Disk snapshot dependency.

## Recommended next candidates

| Proposed app | AKS dependency under test | Source validation and expected OpenShift behavior |
| --- | --- | --- |
| `aks-monitoring-orders` | Azure Monitor managed Prometheus, using `azmonitoring.coreos.com/v1` `ServiceMonitor` for an app that exposes a counter on `/metrics`. | On AKS, query the counter before and after a known number of requests to prove actual collection. On OpenShift, map the monitor to the supported monitoring API, typically `monitoring.coreos.com/v1` with user workload monitoring enabled, and verify it collects the same metric. Check scrape port names, selectors, and namespace scope. |
| `aks-workload-identity-reader` | Microsoft Entra Workload ID. A small API reads a known test blob through the Azure SDK. The pod template uses `azure.workload.identity/use: "true"`; its `ServiceAccount` has `azure.workload.identity/client-id`. | Verify the expected blob checksum without static credentials. A control workload without the federation setup must fail authentication or authorization, not DNS. On OpenShift, preserving access requires a supported credential mechanism for the target. If retaining federation, validate the target issuer, namespace, service account subject, and audience. |
| `aks-private-acr` | A test app uses an image pinned by digest from private Azure Container Registry. AKS pulls it using the kubelet's configured ACR access, with no application `imagePullSecrets`. | Confirm the pull on a node without a cached copy. On OpenShift, configure registry credentials or mirror the image and verify a fresh pull of the expected digest. This exercises a dependency that may not appear in the workload manifest as a Kubernetes object. |
| `aks-keyvault-csi` | Azure Key Vault provider for Secrets Store CSI Driver. The workload mounts an inline `secrets-store.csi.k8s.io` volume referencing `secrets-store.csi.x-k8s.io/v1` `SecretProviderClass` with `provider: azure`. | Rotate a dedicated test value and verify the app sees the updated mounted file without printing secret contents. On OpenShift, configure an equivalent driver and provider or replace the secret delivery mechanism. Recheck rotation if it is part of the target contract. Keep this separate from the Workload ID app so authentication and CSI mount failures can be diagnosed independently. |

The [recorded AKS inventory](../AKS_API.md) lists the Azure Monitor API, but that alone does not prove scraping works. This makes monitoring the first candidate to check on the existing cluster. Confirm Azure permissions and resources before scheduling Workload ID or ACR tests. Key Vault CSI needs a separate add-on check: its API was absent from the recorded AKS profile.

## Additional candidates for other AKS profiles

| Proposed app | What it adds | Requirement or target decision |
| --- | --- | --- |
| `aks-gateway-routing` | Two HTTP backends behind a `Gateway` and `HTTPRoute`. Check host/path matching, a header rule, and an unmatched request. Record the Azure controller and `GatewayClass`, `Accepted` and `Programmed` status where applicable, and actual traffic behavior. | The recorded cluster did not serve Gateway API. Use a profile with an installed AKS Gateway API implementation. Map the class and route behavior only if the target supports it; an OpenShift `Route` does not express every Gateway API rule. |
| `aks-servicebus-worker` | A small worker consumes messages from a dedicated Azure Service Bus queue and scales through a KEDA `ScaledObject`. Verify that a seeded backlog triggers scale-up and drains before the worker scales down. | The recorded cluster did not serve `keda.sh`. Requires KEDA, queue access, and a supported authentication method. On OpenShift, verify a compatible scaler and broker access or explicitly replace the scaling behavior. |
| `aks-azurefiles-nfs` | Reuse the SMB test app with Azure Files NFS and add checks for numeric ownership, links, and root squash where those are part of the profile. Keep the SMB and NFS results separate. | Requires an NFS-capable Azure Files share, CSI support, and network reachability. The target RWX backend must satisfy the app's filesystem behavior, not just bind the PVC. |
| `aks-azure-disk-snapshot-restore` | Reuse a data-bearing Azure Disk workload. Create a `VolumeSnapshot` and restore it to a second PVC on AKS, then verify seeded contents. | Check for a working snapshot controller, Azure Disk CSI support, and a matching `VolumeSnapshotClass`. Treat Azure snapshot handles as source storage artifacts. If the target cannot restore them, migrate from a source-restored PVC rather than copying the snapshot objects. |

For each new role, record the exact AKS profile, the app-authored objects and fields, a source-side functional result, and the expected target behavior. Keep controller-generated state and cloud infrastructure details separate from deployable fixtures. See the [AKS validation backlog](../AKS.md#validation-backlog) for the related migration scenarios.
