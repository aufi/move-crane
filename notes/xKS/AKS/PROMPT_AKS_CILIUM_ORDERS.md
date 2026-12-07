# Implementation prompt: AKS Cilium orders test app

Implement a runnable Ansible role named `aks-cilium-orders` in [`migtools/k8s-apps-deployer`](https://github.com/migtools/k8s-apps-deployer) for [Crane #1138](https://github.com/migtools/crane/issues/1138). The role should prove that a namespaced Cilium policy on AKS allows the intended client to use the orders API and blocks a second client. Its manifests will be used as fixtures for later AKS-to-OpenShift migration tests.

## Starting points

- Inspect [`xks2ocp-network-isolated-orders`](https://github.com/migtools/k8s-apps-deployer/tree/main/k8sdeployer/ansible/roles/xks2ocp-network-isolated-orders) for the existing orders API, seeded data, and validation patterns. Reuse the application and images where practical. Leave the portable role's behavior intact.
- Inspect [PR #21](https://github.com/migtools/k8s-apps-deployer/pull/21) for the AKS role conventions, especially deploy, validate, and cleanup. Follow the current repository's conventions if they differ from the PR.
- The [AKS API inventory](https://github.com/aufi/move-crane/blob/main/notes/xKS/AKS_API.md#cilium-data-plane) records `cilium.io/v2`. Check the actual test cluster at run time. [Microsoft documents L3/L4 Cilium policy support](https://learn.microsoft.com/en-us/azure/aks/azure-cni-powered-by-cilium#can-i-use-ciliumnetworkpolicy-custom-resources-instead-of-kubernetes-networkpolicy-resources) without Advanced Container Networking Services.

## Implement

1. Deploy the orders API, PostgreSQL, and their internal `ClusterIP` services into a dedicated test namespace. Reuse the existing role's deterministic seed data. Keep this fixture focused on network behavior; do not add Azure load balancer, ingress, or Azure-specific storage requirements.
2. Use namespaced `cilium.io/v2` `CiliumNetworkPolicy` objects for the tested paths. Allow the designated client to reach the API on its application port and the API to reach PostgreSQL. Account for DNS wherever the workload requires it. Use explicit workload labels so other pods in the namespace cannot reach the API by default. Do not leave an overlapping Kubernetes `NetworkPolicy` in the fixture that could account for the same deny result. Keep the rules to L3/L4 selectors and ports so they have a straightforward Kubernetes `NetworkPolicy` equivalent.
3. Preflight the Cilium API and the permissions needed for the namespace-scoped role. If the API is absent, report the missing prerequisite; do not install CRDs or change cluster-wide networking. Serving the API is not proof of enforcement.
4. Provide repeatable deploy, validate, and cleanup operations. Cleanup should remove only resources owned by the fixture. Document namespace ownership and any persistence or cleanup behavior inherited from the base app.

## Accept when

- An allowed client Job reaches the orders API and verifies an order write/read against deterministic data. A denied client Job uses the same target and port, has a distinct label, and cannot establish the connection within a bounded timeout. Run the positive control during the same validation, confirm that the denied client can resolve the service, and fail on DNS errors or validation Job failures rather than counting them as policy enforcement. Allow for policy reconciliation before evaluating the expected deny.
- An independent validate run can be repeated without duplicate seed data or stale Job results being mistaken for success. Record the AKS/Cilium versions and actual positive and negative results if a live cluster is available. Otherwise, run the applicable repository checks and record that runtime validation is pending.
- Provide a sanitized source fixture with the workload manifests and authored Cilium policy. If collected, keep any generated `CiliumEndpoint` as separate discovery evidence, outside the deployable fixture. Do not include credentials or live Secret contents.
- The role README explains the target expectation: map these specific rules to standard Kubernetes `NetworkPolicy` on an OpenShift target that enforces it, omit generated Cilium endpoint state, and repeat both client checks. Implementing the Crane transformation or running the full migration is out of scope for this role.
