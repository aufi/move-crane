# AKS migration test applications

Use this workflow when adding an AKS source fixture to `migtools/k8s-apps-deployer`. It summarizes [PR #21](https://github.com/migtools/k8s-apps-deployer/pull/21), the proposed [migration fixture README standard](https://github.com/migtools/k8s-apps-deployer/blob/62f1e95746dc9693bed47759374c9751806e33cf/docs/migration-fixture-readme.md), and the PR's [deployer contributor guidance](https://github.com/migtools/k8s-apps-deployer/blob/62f1e95746dc9693bed47759374c9751806e33cf/AGENTS.md). Check the deployer's current guidance when starting a new role.

## Build and verify a fixture

1. **Pick one migration behavior.** Identify the source-specific object, field, or external dependency and define what OpenShift must preserve, recreate, or reject. Keep intentional source incompatibilities intact. If adapting a provider sample, record its upstream revision and license, pin the images, and keep unrelated components out of the fixture.
2. **Make the role reproducible.** Provide independent `k8sdeploy deploy`, `validate`, and `remove` actions. Use an explicit cluster context, a dedicated namespace, and the same relevant overrides for all three actions. For a non-admin user, document the existing-namespace path and required permissions. Run `remove` explicitly if cleanup needs overrides: `deploy -f` does not forward them to cleanup. Test a second run when changing deploy or remove behavior.
3. **Verify rollout and application behavior on the source.** Wait for the current revision to finish rolling out; ready and updated replica counts alone can refer to different pods during a rolling update. Then test a real application operation. For persistent fixtures, create a source-only record or file that deployment and validation cannot regenerate. Use a client on the network whose access is being tested.
4. **Export and document the expected migration.** Record the pinned Crane revision and plugins, keep a sanitized copy of the authored manifests, actual export, and transformed output or diff. Preserve provider fields and consistent references during redaction. Document target prerequisites, who supplies them, and how to check them. Separate rendering from applying; show manual changes as a diff. For PVCs, record claim and StorageClass mappings, the transfer method, and when writers stop and resume.
5. **Validate the migrated workload and clean up.** Apply the transformed workload to the stated OpenShift profile and verify actual pod admission and application behavior without redeploying or reseeding the fixture. Read the source-only marker before attempting a new write. For private access, specify where the client runs and confirm that an unintended public path was not introduced. Document cleanup on both clusters and identify any shared or retained cloud resources. Record unrun or blocked stages rather than inferring success from syntax checks or source deployment.

## In-cluster validation Jobs

PR #21 uses temporary Kubernetes Jobs because the runner can reach the API server without necessarily being able to reach the app's private endpoint. This is a useful pattern when the validation needs an in-cluster network path or tools missing from the upstream app images. It keeps the validator out of the application containers.

- Use a dedicated, pinned validator image and a temporary Job name. Run without a mounted API token when the validator only makes application requests.
- Wait for Job completion or failure with a deadline. Capture the logs before deleting the Job in both cases. A transient read failure can be retried within a bounded window; avoid retrying a write blindly if it might have succeeded.
- In the Store Demo, one Job reads the catalog through the internal Azure Load Balancer, and another submits an order through the in-cluster storefront and reads it back through the makeline API. The optional runner check tests a different path. The role README reports source checks on AKS and says Crane export and OpenShift runtime checks were still pending at the reviewed revision.

## Role README structure

Use these eight second-level headings, in order, from the proposed standard:

1. Migration scenario
2. Prerequisites
3. Deploy and validate on the source
4. Export and migrate with Crane
5. Expected OpenShift changes
6. Validate on OpenShift
7. Cleanup
8. Verification status

Under **Expected OpenShift changes**, record the object and field, source behavior, expected target, and owner and reason. Under **Verification status**, use a `Stage | Status | Evidence or blocker` table with `Passed`, `Failed`, `Not run`, or `Not applicable`. Record the run date, role revision, cluster versions, and relevant configuration. Report source validation, export, transform, transfer, target admission, runtime, and cleanup separately. A manually corrected target can prove the design works; it does not prove Crane generated it.

## Workload notes and prompts

- [AKS Cilium provisioning for the test lab](AKS_CILIUM_PROVISIONING.md)
- [AKS profile coverage gaps in ocpctl](AKS_PROFILE_COVERAGE_GAPS.md)
- [Coverage gaps for AKS-to-OpenShift migration](AKS_TO_OPENSHIFT_WORKLOAD_COVERAGE.md)
- [Additional AKS test applications](AKS_ADDITIONAL_TEST_APPLICATIONS.md)
- [Cilium orders implementation prompt](PROMPT_AKS_CILIUM_ORDERS.md)
- [Azure Files RWX implementation prompt](PROMPT_AKS_AZUREFILES_RWX.md)
