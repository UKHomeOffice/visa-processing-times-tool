# VIPTT App Helm Chart

A comprehensive Helm chart for deploying the VIPTT (Visa-Processing-Times-Tool) application on Kubernetes, including support for Redis caching, Nginx proxy, ingress, and network policies.

## Overview

This Helm chart packages the VIPTT application with all its components:
- **Application Deployment**: Main VIPTT app with Nginx proxy sidecar
- **Redis Cache**: Session and data caching
- **Services**: ClusterIP services for app and Redis
- **Ingress**: External and internal ingress (TLS and load balancer settings are supplied through ingress annotations)
- **Network Policies**: Security controls for pod-to-pod communication
- **ConfigMaps**: Application configuration management

## Chart Structure

```
./
├── Chart.yaml                      # Chart metadata
├── values.yaml                     # Default values
├── README.md                       # This file
└── templates/
    ├── _helpers.tpl               # Template helpers and variables
    ├── app-deployment.yaml        # Application deployment
    ├── app-service.yaml           # Application service
    ├── app-configmap.yaml         # Application configuration
    ├── app-ingress-external.yaml  # External ingress
    ├── app-ingress-internal.yaml  # Internal ingress
    ├── app-networkpolicy-egress.yaml
    ├── app-networkpolicy-external.yaml
    ├── app-networkpolicy-internal.yaml
    ├── app-pdb.yaml               # Pod Disruption Budget (replicas > 1)
    ├── redis-deployment.yaml      # Redis deployment
    ├── redis-service.yaml         # Redis service
    ├── redis-configmap.yaml       # Redis configuration
    ├── redis-networkpolicy.yaml   # Redis network policy
    └── external-secrets.yaml      # ExternalSecrets for secrets with a remoteKey
```

## Configuration

### Key Parameters

#### Global Settings
```yaml
global:
  namespace: <namespace>
  environment: <environment>
```

#### Application
```yaml
app:
  name: <app-name>
  replicas: 1

image:
  repository: <image-repository>
  tag: <image-tag>
  pullPolicy: IfNotPresent

nginx:
  image: <nginx-image>
  env:
    - name: <nginx-env-var-name>
      value: <nginx-env-var-value>
```

`nginx.env` is optional and is not set in the default `values.yaml`.

Other optional values: `command` overrides the app container command, `tolerations` sets pod tolerations, `nameOverride` and `fullnameOverride` override chart naming, and `branch.enabled` with `branch.name` appends a branch suffix to the app name (used for per-branch deployments).

#### Labels

```yaml
commonLabels:
  team: platform
  owner: app-team
```

Any key/value pairs under `commonLabels` are added to app and redis Deployment metadata labels and pod template labels.

#### Ingress Configuration
```yaml
ingress:
  externalEnabled: true
  internalEnabled: true
  external:
    className: "<external-ingress-class>"
    host: "<external-hostname>"
    annotations: {}
  internal:
    className: "<internal-ingress-class>"
    host: "<internal-hostname>"
    annotations: {}
```

Set `externalEnabled` and `internalEnabled` according to the ingress endpoints you need.
When an ingress is enabled, both `className` and `host` are required for that ingress.

#### Redis Configuration
Redis is disabled by default (`redis.enabled: false`). Enable it to deploy the Redis cache and its service and network policy.

```yaml
redis:
  enabled: true
  name: redis
  image: <redis-image>
  port: 6379
  replicas: 1
  resources:
    requests:
      cpu: "20m"
      memory: "100Mi"
    limits:
      cpu: "100m"
      memory: "200Mi"
```

#### Environment Variables
```yaml
env:
  TZ: Europe/London
  NODE_TLS_REJECT_UNAUTHORIZED: "0"
  REDIS_PORT: "6379"
  USE_MOCKS: "false"
```

#### Required Secret Inputs
The application expects one Kubernetes Secret reference to be provided through values:

```yaml
secrets:
  sessionSecret:
    name: <session-secret-name>
    key: <session-secret-key>
```

If `externalSecrets.enabled` is used, this secret name/key is still the input the application consumes.

For External Secrets integration, each secret entry can also include:

```yaml
secrets:
  sessionSecret:
    remoteKey: <remote-secret-name-or-path>
    remoteProperty: <optional-property-name>
```

- `remoteKey` is the upstream secret name/path in the external provider; when set, an `ExternalSecret` is rendered for that entry.
- `remoteProperty` is used to select a specific field from the upstream secret referenced by `remoteKey`.

The External Secrets store reference is configured separately:

```yaml
externalSecrets:
  enabled: true
  secretStoreRef:
    name: <secret-store-name>
    kind: SecretStore
```

`secretStoreRef` points to an existing `SecretStore` (or `ClusterSecretStore`) resource where provider details (for example AWS Secrets Manager region/auth) are defined. `externalSecrets.refreshInterval` (default `1h`) controls how often the secrets are re-synced.

The chart does not inject `NOTIFY_KEY` or `QUERY_KEY`. If the application needs either, supply it through `envFromSecret` below.

#### Environment Variables From A Secret

Config that should not be held in the deployment repository can be supplied from a Secret instead of the ConfigMap. Every key in the Secret becomes an environment variable of the same name, so keys must be valid environment variable names.

```yaml
envFromSecret:
  enabled: true
  name: viptt-app-config
  remoteKey: <remote-secret-name-or-path>
```

- `name` is the Kubernetes Secret mounted into the app container via `envFrom`.
- `remoteKey` is optional. When set alongside `externalSecrets.enabled`, an `ExternalSecret` is rendered that extracts every property of the remote secret into `name`. Leave it empty when the Secret is created outside this chart.

The remote secret is expected to be a JSON object whose keys are the environment variable names, for example:

```json
{
  "FEEDBACK_INBOX": "someone@example.gov.uk",
  "FEEDBACK_TEMPLATE_ID": "00000000-0000-0000-0000-000000000000"
}
```

Precedence is worth noting. `envFrom` sources are applied in order, so this Secret overrides any key of the same name in the ConfigMap. Variables set explicitly in the container `env` list (`TZ`, `NODE_TLS_REJECT_UNAUTHORIZED`, `REDIS_PORT`, `REDIS_HOST`, `USE_MOCKS`, `SESSION_SECRET`) always win and cannot be overridden this way.

## Validation

From the repository root, with Helm and the `helm-unittest` plugin installed:

```sh
helm lint charts/viptt --strict
helm template viptt charts/viptt | kubeconform -strict -ignore-missing-schemas -summary
bash test/helm/app-name-test.sh
```

To check an environment, add `-f <path-to-environment-values.yaml>` to the `helm lint` and `helm template` commands.

The helper tests use a temporary chart fixture so test resources are not included in deployments.

## Customization

### Custom ConfigMap Values

Add application-specific configuration in `values.yaml`:

```yaml
configMap:
  data:
    APP_SETTING_1: "value1"
    APP_SETTING_2: "value2"
    REDIS_CLUSTER: "<redis-service-fqdn>"
```

### Custom Resource Limits

```yaml
resources:
  app:
    requests:
      cpu: "50m"
      memory: "256Mi"
    limits:
      cpu: "500m"
      memory: "512Mi"
  nginx:
    requests:
      cpu: "20m"
      memory: "64Mi"
    limits:
      cpu: "200m"
      memory: "256Mi"
```

## Health Checks

Health checks are enabled by default:

```yaml
healthChecks:
  enabled: true
  liveness:
    path: /healthz/ping
    initialDelaySeconds: 10
    periodSeconds: 10
  readiness:
    path: /healthz/readiness
    initialDelaySeconds: 15
    periodSeconds: 5
  startup:
    enabled: true
    path: /healthz/ping
    periodSeconds: 5
    failureThreshold: 24
```

The startup probe holds off liveness and readiness checks until the app first answers, allowing up to `periodSeconds * failureThreshold` (2 minutes by default) to start. Set `healthChecks.startup.enabled: false` to remove it.

The nginx sidecar and Redis container also use TCP liveness and readiness probes by default. Configure their timings under `nginx.healthChecks` and `redis.healthChecks`.

## Availability

Pod anti-affinity is enabled by default to spread application and Redis replicas across availability zones when possible:

```yaml
podAntiAffinity:
  enabled: true
```

For application deployments with more than one replica, a Pod Disruption Budget is enabled by default:

```yaml
podDisruptionBudget:
  enabled: true
  minAvailable: 1
```

## Security

### Network Policies
Network policies restrict traffic to and from the application:
- External ingress from namespaces labeled `name=ingress-external` and optional CIDRs in `networkPolicies.externalIngressCIDRs`
- Internal ingress from namespaces labeled `name=ingress-internal` and optional CIDRs in `networkPolicies.internalIngressCIDRs`
- Redis access only from application pods
- Egress from the application to DNS (`kube-system`), to Redis, and optionally to the CIDRs in `networkPolicies.egress.redisServiceCIDRs` (Redis port) and `networkPolicies.egress.externalHttpsCIDRs` (TCP 443)

Enable/disable with:
```yaml
networkPolicies:
  enabled: true
  externalIngress: true
  internalIngress: true
  internalIngressCIDRs: []
  externalIngressCIDRs: []
  redisAccess: true
  egress:
    enabled: true
    redisServiceCIDRs: []
    externalHttpsCIDRs: []
```

Under default-deny, the application can only reach external HTTPS endpoints that are covered by `egress.externalHttpsCIDRs`.

#### Why the CIDR lists matter

On the Core Cloud EKS clusters no namespace carries the `name=ingress-internal` or
`name=ingress-external` label, so those namespace selectors match nothing. Under
default-deny the CIDR lists are what actually permit load balancer traffic and
health checks.

Both ingresses use `alb.ingress.kubernetes.io/target-type: ip`, so the ALB connects
directly to pod IPs from its own ENIs rather than via a node port. The CIDRs must
therefore be the load balancer subnets:

| List | Subnets |
| --- | --- |
| `internalIngressCIDRs` | tagged `kubernetes.io/role/internal-elb` |
| `externalIngressCIDRs` | tagged `kubernetes.io/role/elb` |

If you enable an ingress and leave its list empty, the ALB will be created and its
listener rule will be correct, but it will not be able to reach the pods. Targets
report unhealthy and requests return 503.

### Security Context
All containers run as non-root:
```yaml
securityContext:
  runAsNonRoot: true
```
