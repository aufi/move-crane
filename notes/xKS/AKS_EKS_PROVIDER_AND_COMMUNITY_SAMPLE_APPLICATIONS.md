# Provider and community sample applications for AKS and EKS

**Research date:** 2026-11-27

Microsoft's **AKS Store Demo** and AWS's **Retail Store Sample App** are the best starting points for provider-maintained examples. Both have a working storefront, multiple services, public container images, and ready-to-use Kubernetes manifests. **Yelb** is a smaller choice for testing the same workload on both providers. Microsoft documents its migration from EKS to AKS, and AWS uses it in an EKS tutorial.

This report is based on provider documentation and published manifests. The applications were not deployed or tested on live clusters for this report.

The commands below assume an existing cluster and `kubectl` configured for the intended cluster.

The OpenShift notes distinguish standard Kubernetes objects from provider-specific labels, controllers, storage drivers, and external services. For example, OpenShift supports a `Service` of type `LoadBalancer`, but whether it gets an address depends on the target cluster's load balancer implementation. For HTTP traffic, a `ClusterIP` service with an OpenShift `Route` is another option.

## AKS Store Demo (Microsoft)

This pet store has a customer-facing web UI for browsing products and placing orders. The order service puts orders on a RabbitMQ queue. The full application adds an admin UI for managing products and viewing orders, a worker that processes orders, DocumentDB, and simulated customers and workers.

### Deployment

- The [Microsoft Learn quickstart](https://learn.microsoft.com/en-us/azure/aks/learn/quick-kubernetes-deploy-cli#deploy-the-application) deploys the storefront, product service, order service, and RabbitMQ. Its manifest targets an AKS user node pool. Replace both RabbitMQ password placeholders before applying it.
- The [full manifest](https://github.com/Azure-Samples/aks-store-demo/blob/main/aks-store-all-in-one.yaml) targets Linux nodes and runs RabbitMQ and DocumentDB inside the cluster. It excludes the optional AI service and does not require Cosmos DB or Service Bus.
- The [Azure Developer CLI deployment](https://github.com/Azure-Samples/aks-store-demo/blob/main/docs/azd.md) can provision Azure infrastructure and deploy the app through Helm. It supports optional Azure OpenAI, Cosmos DB, and Service Bus integrations.

To deploy the full variant on an existing cluster:

```bash
kubectl create namespace pets
kubectl -n pets apply -f https://raw.githubusercontent.com/Azure-Samples/aks-store-demo/main/aks-store-all-in-one.yaml
kubectl -n pets get pods
kubectl -n pets get svc store-front store-admin
```

The full manifest exposes both web UIs as `LoadBalancer` services. Open the address assigned to `store-front`, browse the catalog, and place an order. Use `store-admin` to check the order. The full manifest has no PersistentVolumeClaims (PVCs).

[Source repository](https://github.com/Azure-Samples/aks-store-demo)

### AKS-specific dependencies and OpenShift impact

- **Quickstart manifest:** All objects use standard Kubernetes APIs, but the workloads select nodes with `kubernetes.azure.com/mode: user`. On a typical OpenShift cluster no nodes have that label, so the pods stay `Pending`. Remove that selector or map it to the target node label. The `kubernetes.io/os: linux` selector is portable.
- **Full manifest:** It uses standard `Deployment`, `StatefulSet`, `Service`, `Secret`, and `ConfigMap` objects. It has no AKS-specific selectors, custom resources, or Azure storage classes. `store-front` and `store-admin` can use OpenShift routes if the target does not provide an external load balancer.
- **Optional Azure integrations:** The [Helm service account template](https://github.com/Azure-Samples/aks-store-demo/blob/main/charts/aks-store-demo/templates/service-account.yaml) uses `azure.workload.identity/client-id`, and enabled workloads use the `azure.workload.identity/use` pod label. Standard OpenShift does not act on those settings by itself. To retain Azure OpenAI, Cosmos DB, or Service Bus, configure authentication and network access on the target separately. The separate [KAITO overlay](https://github.com/Azure-Samples/aks-store-demo/tree/main/kustomize/overlays/kaito) also adds `Workspace` (`kaito.sh/v1alpha1`) with an Azure GPU VM type and `ServiceMonitor` (`azmonitoring.coreos.com/v1`). Those API groups require their corresponding operators or add-ons and should not be assumed to exist on OpenShift.

## Retail Store Sample App (AWS)

This storefront is the sample workload used by the [EKS Workshop](https://github.com/aws-samples/eks-workshop-v2/blob/main/website/docs/introduction/getting-started/about.md). It has separate services for the UI, product catalog, shopping cart, orders, and checkout. The standalone manifest runs MySQL for the catalog, DynamoDB Local for carts, PostgreSQL and RabbitMQ for orders, and Redis for checkout.

### Deployment

Apply the [v1.6.3 release manifest](https://github.com/aws-containers/retail-store-sample-app/releases/download/v1.6.3/kubernetes.yaml) to an existing cluster:

```bash
kubectl create namespace retail-store
kubectl -n retail-store apply -f https://github.com/aws-containers/retail-store-sample-app/releases/download/v1.6.3/kubernetes.yaml
kubectl -n retail-store get pods
kubectl -n retail-store get svc ui
```

The `ui` service is a `LoadBalancer`. Open its assigned address, add a product to the cart, and complete checkout to exercise the backend services. The standalone manifest uses `emptyDir` for MySQL and PostgreSQL. To test disk-backed storage, the [EKS Workshop has a separate lab that gives the catalog database an EBS-backed PVC](https://github.com/aws-samples/eks-workshop-v2/blob/main/website/docs/fundamentals/storage/ebs/statefulset-with-ebs.md).

For a deployment that also provisions AWS infrastructure, the project provides a [minimal EKS Terraform variant with in-cluster dependencies](https://github.com/aws-containers/retail-store-sample-app/tree/main/terraform/eks/minimal) and a [default EKS variant with managed services such as RDS and DynamoDB](https://github.com/aws-containers/retail-store-sample-app/tree/main/terraform/eks/default).

[Source repository and deployment guide](https://github.com/aws-containers/retail-store-sample-app#kubernetes)

### EKS-specific dependencies and OpenShift impact

- **Standalone v1.6.3 manifest:** It uses standard Kubernetes objects, with no EKS-specific API groups, IAM annotations, or AWS storage classes. The local DynamoDB container and images from public ECR do not require an EKS cluster. The `ui` service can use an OpenShift `Route` if a load balancer is unavailable.
- **Default EKS Terraform variant:** The [cart service account](https://github.com/aws-containers/retail-store-sample-app/blob/main/terraform/eks/default/values/carts.yaml) uses `eks.amazonaws.com/role-arn` for IAM Roles for Service Accounts (IRSA). The [IAM trust configuration](https://github.com/aws-containers/retail-store-sample-app/blob/main/terraform/eks/default/iam.tf) uses the source EKS cluster's OIDC issuer. Copying the `ServiceAccount` to OpenShift does not carry that trust or the credential injection with it. To keep managed DynamoDB, configure AWS authentication for the target. The connections to RDS, ElastiCache, and Amazon MQ also need to be reachable from the target. These managed services are external to the Kubernetes manifests.
- **EBS workshop variant:** The MySQL StatefulSet requests `ebs-csi-default-sc`, which the workshop configures with the `ebs.csi.aws.com` provisioner. `StorageClass` and PVC are standard objects, but that class and driver may be absent on the target. Map the PVC to a compatible target class and transfer the data separately. An OpenShift cluster on AWS may already have EBS CSI under a different class name.
- **OpenShift admission:** The standalone manifest sets `runAsUser: 1000` and `fsGroup: 1000` for several application pods. These fixed IDs can conflict with the target namespace's allocated ranges under [OpenShift Security Context Constraints](https://github.com/openshift/openshift-docs/blob/main/modules/security-context-constraints-about.adoc). Check admission and verify that the images can run with the UID and group assigned by OpenShift.

## Yelb (community, documented for AKS and EKS)

[Yelb](https://github.com/mreferre/yelb) is a restaurant voting app with four components: an Angular frontend, an API, Redis for page views, and PostgreSQL for votes. The interface shows the current vote totals, which makes it easy to check whether data survived a migration.

### Deployment

The [base manifest used in the AWS walkthrough](https://github.com/aws/aws-app-mesh-examples/blob/main/walkthroughs/eks-getting-started/infrastructure/yelb_initial_deployment.yaml) creates the `yelb` namespace, all four deployments, and their services. For a basic application check on either cluster, use `port-forward` after the pods are ready:

```bash
kubectl apply -f https://raw.githubusercontent.com/aws/aws-app-mesh-examples/main/walkthroughs/eks-getting-started/infrastructure/yelb_initial_deployment.yaml
kubectl -n yelb get pods
kubectl -n yelb port-forward svc/yelb-ui 8080:80
```

Open `http://localhost:8080` and cast a vote. The base manifest declares `yelb-ui` as a `LoadBalancer` service. Change it to `ClusterIP` before applying the manifest if the test only needs port forwarding and should not provision a cloud load balancer.

The [AWS walkthrough](https://aws.amazon.com/blogs/containers/protecting-your-amazon-eks-web-apps-with-aws-waf/) adds an Ingress backed by an AWS Application Load Balancer. [Microsoft's EKS-to-AKS walkthrough](https://github.com/Azure-Samples/aks-web-application-replicate-from-aws) covers alternative frontend exposure on AKS. The base PostgreSQL deployment has no persistent volume. Add a PVC before casting votes if the test needs to verify data transfer.

### Provider-specific dependencies and OpenShift impact

- **Base manifest:** It contains only `Namespace`, `Deployment`, and `Service` objects, with no AKS or EKS annotations or custom resources. The API, Redis, and PostgreSQL services are internal. For a basic OpenShift deployment, expose `yelb-ui` through a `Route` backed by a `ClusterIP` service.
- **AWS walkthrough:** The standard `Ingress` selects `ingressClassName: alb` and uses `alb.ingress.kubernetes.io/*` annotations for load balancer scheme, IP targets, and optional AWS WAF association. Those settings require AWS Load Balancer Controller and the corresponding AWS infrastructure. The default OpenShift router does not interpret them. Configure WAF separately if it is part of the migration scope.
- **Azure WAF walkthrough:** The [Application Gateway variant](https://github.com/Azure-Samples/aks-web-application-replicate-from-aws/tree/main/azure/nginx-with-azure-waf) can use the AKS-specific Ingress class `webapprouting.kubernetes.azure.com` and the internal Azure load balancer annotation `service.beta.kubernetes.io/azure-load-balancer-internal`. Its end-to-end TLS setup adds a `SecretProviderClass` with `provider: azure` to retrieve a certificate from Key Vault. `SecretProviderClass` is a CSI driver custom resource, and this configuration also needs the Azure provider. On OpenShift, use the target's ingress and certificate setup or install and configure the required integrations explicitly. Azure Application Gateway and WAF are separate infrastructure.

## 2048 (AWS EKS documentation example)

This browser game has no database. AWS uses it to demonstrate that an Ingress on EKS can provision an Application Load Balancer and route HTTP traffic to a Kubernetes service.

### Deployment

The [EKS User Guide](https://docs.aws.amazon.com/eks/latest/userguide/alb-ingress.html#application-load-balancer-sample-application) assumes the AWS Load Balancer Controller is installed for this walkthrough. The sample manifest creates the `game-2048` namespace, a deployment, a `NodePort` service, and an Ingress with class `alb`. The published manifest requests an internet-facing load balancer. For private access, follow the guide's `internal` variant.

```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v2.14.1/docs/examples/2048/2048_full.yaml
kubectl -n game-2048 get ingress ingress-2048
```

Once the Ingress has an address, open it in a browser and check that the game loads.

### EKS-specific dependencies and OpenShift impact

- **Object types:** The manifest uses standard `Namespace`, `Deployment`, `Service`, and `Ingress` objects. The public ECR image does not require EKS, and the game has no storage or IAM dependencies in this manifest.
- **AWS-specific routing:** `ingressClassName: alb`, `alb.ingress.kubernetes.io/scheme: internet-facing`, and `alb.ingress.kubernetes.io/target-type: ip` only produce the intended result with AWS Load Balancer Controller and suitable AWS networking. On a standard OpenShift target, replace the ALB Ingress with a `Route` to `service-2048`. The service can be changed from `NodePort` to `ClusterIP` for that route. This verifies access to the game on OpenShift; it does not test AWS ALB provisioning.

## Choosing a migration test workload

- **Same workload on AKS and EKS:** Start with Yelb. Use the same application manifests on both clusters and adapt how the frontend is exposed to each environment. For a larger workload, use the AKS Store Demo full manifest or the AWS Retail Store standalone manifest. Neither variant requires a managed database or message broker.
- **Persistent data transfer:** Add a PersistentVolumeClaim (PVC) to Yelb's PostgreSQL before casting test votes. The PostgreSQL deployment in the published walkthrough has no persistent volume. The AKS Store Demo full manifest also has no PVCs, and the AWS Retail Store release manifest uses `emptyDir` for MySQL and PostgreSQL. For an existing provider example with a PVC, use the [EKS Workshop lab that backs the Retail Store catalog's MySQL with EBS](https://github.com/aws-samples/eks-workshop-v2/blob/main/website/docs/fundamentals/storage/ebs/statefulset-with-ebs.md).
- **EKS ingress smoke test:** Use 2048 when the goal is to check ingress and load balancer provisioning without bringing up a database.
