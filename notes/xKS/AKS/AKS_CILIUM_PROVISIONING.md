# Azure CNI powered by Cilium for the AKS test lab

The Jenkins-provisioned development cluster reported for this test runs Azure CNI with `azure-cns` and Azure Network Policy Manager (`azure-npm` `v1.9.4-2`). It does not serve `cilium.io/v2`, so it cannot run the [Cilium orders fixture](PROMPT_AKS_CILIUM_ORDERS.md). The [AKS API inventory](../AKS_API.md#cilium-data-plane) records a cluster that served that API.

## Jenkins provisioning option

Add an opt-in `AKS_NETWORK_PROFILE` choice to the AKS cluster creation job. Use the provisioner's naming conventions when wiring it in.

| Choice | Cluster creation settings |
| --- | --- |
| `azure-npm` (default) | Keep the existing Azure CNI and Azure Network Policy Manager settings. Builds that omit the parameter use this path. |
| `azure-cni-cilium` | Use `--network-plugin azure --network-dataplane cilium`. Omit `--network-policy azure` in this branch. AKS manages Cilium, which enforces the network policies. |

Apply the choice when creating a new Linux AKS Standard test cluster. Retain the job's IP assignment mode and network settings if they support Cilium. Reject incompatible settings rather than silently switching modes or falling back to NPM. For a separate test cluster, Microsoft recommends Azure CNI Overlay for most scenarios. The L3/L4 fixture does not require Advanced Container Networking Services.

## Create a standalone test cluster

This example uses Overlay and assumes an existing resource group and Azure CLI 2.48.1 or later. Set `AKS_RG`, `AKS_NAME`, `AZURE_REGION`, and `AKS_POD_CIDR` before running it. Use a fresh cluster name and a pod CIDR that does not overlap the lab's connected networks, node subnet, or service CIDR.

```bash
az aks create \
  --resource-group "$AKS_RG" \
  --name "$AKS_NAME" \
  --location "$AZURE_REGION" \
  --network-plugin azure \
  --network-plugin-mode overlay \
  --pod-cidr "$AKS_POD_CIDR" \
  --network-dataplane cilium \
  --generate-ssh-keys
```

## Verify the profiles

For the Cilium job, use the kubeconfig and explicit `AKS_CONTEXT` for the new cluster. Run these checks after provisioning and before deploying the fixture:

```bash
az aks show --resource-group "$AKS_RG" --name "$AKS_NAME" \
  --query 'networkProfile.{plugin:networkPlugin,mode:networkPluginMode,dataplane:networkDataplane,policy:networkPolicy}' \
  --output yaml
kubectl --context "$AKS_CONTEXT" -n kube-system rollout status daemonset/cilium --timeout=5m
kubectl --context "$AKS_CONTEXT" api-resources --api-group=cilium.io --cached=false
```

- Confirm `plugin: azure` and `dataplane: cilium`, a ready Cilium DaemonSet, and a namespaced `CiliumNetworkPolicy` served at `cilium.io/v2`. Confirm the `azure-npm` DaemonSet is absent and record the AKS version and Cilium image.
- Run the [fixture's allowed and denied client checks](PROMPT_AKS_CILIUM_ORDERS.md#accept-when). API discovery and DaemonSet readiness alone do not prove policy enforcement.
- Run the Jenkins job without the new parameter and confirm it still provisions Azure CNI with Azure NPM.

Jenkins integration and live AKS validation are pending. See [Microsoft's AKS Cilium guide](https://learn.microsoft.com/en-us/azure/aks/azure-cni-powered-by-cilium) for supported versions, IP assignment modes, and limitations.
