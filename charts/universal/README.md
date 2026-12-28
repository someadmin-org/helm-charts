# universal

![Version: 1.1.0](https://img.shields.io/badge/Version-1.1.0-informational?style=flat-square) ![Type: application](https://img.shields.io/badge/Type-application-informational?style=flat-square)

<img src="assets/universal.png" alt="Universal" width="520">

Deploy any combination of a Deployment, DaemonSet, ConfigMap, Service, Ingress
and ServiceAccount. Use [extraObjects](#extra-objects) for other Kubernetes
resources, including custom resources. Everything is optional. The default
[values.yaml](values.yaml) renders no resources.

## Try the examples

The [deployment example](examples/deployment.yaml) enables Deployment, Service,
Ingress and ServiceAccount. The [daemonset example](examples/daemonset.yaml)
enables DaemonSet, ConfigMap, Service and ServiceAccount (configured for
`local-path-exporter`). Preview either from the repository root.

```sh
helm template demo ./charts/universal -f ./charts/universal/examples/deployment.yaml
helm template demo ./charts/universal -f ./charts/universal/examples/daemonset.yaml
```

Replace the example image and hosts before installing. Use the same
`metadata` and `spec` fields you would put in a Kubernetes manifest.
For a private registry, set `deployment.spec.template.spec.imagePullSecrets`
to a list of existing pull secrets. Configure `ingress.spec.ingressClassName`
and `ingress.spec.tls` for your cluster, or disable routing with
`--set ingress.enabled=false`.

## Configure an application

For a standalone Deployment, a values file can be as small as this.

```yaml
deployment:
  enabled: true
  spec:
    template:
      spec:
        containers:
          - name: worker
            image: registry.example.com/worker:1.0
            env:
              - name: DEBUG
                value: "false"
              - name: API_KEY
                valueFrom:
                  secretKeyRef:
                    name: worker-credentials
                    key: api-key
```

Quote literal environment values, including numbers and booleans. Use
`envFrom` on a container to load a whole existing Secret or ConfigMap.
Helm replaces lists when layering values files, so include the full
`containers` list when overriding it.

## How the resources connect

| Switch | Default behavior when enabled |
| --- | --- |
| `deployment.enabled` | Generates a selector from the app name and release name. Copies `spec.selector.matchLabels` to the pod labels, taking precedence over conflicting labels. |
| `daemonSet.enabled` | Same selector, pod label, ServiceAccount, and ConfigMap checksum behavior as `deployment`. |
| `configMap.enabled` | Creates a ConfigMap from native `data`, `binaryData`, and `immutable` fields. Adds a `checksum/config` pod annotation on enabled Deployment/DaemonSet pods unless you specify one, triggering rollouts when data changes. |
| `service.enabled` | Selects the Deployment's or DaemonSet's pods when one is present. Set `service.spec.selector` explicitly when both are enabled, for a custom selector, or `{}` for a selectorless Service. Services of type `ExternalName` get no automatic selector. |
| `ingress.enabled` | Fills in missing path backends when the chart creates a single-port Service. Otherwise, supply a Kubernetes `backend` on each path or use `ingress.spec.defaultBackend` alone. |
| `serviceAccount.create` | Creates an account and assigns it to the Deployment/DaemonSet unless the pod specifies `serviceAccountName`. Put `automountServiceAccountToken`, `imagePullSecrets` and `secrets` directly under `serviceAccount`. |

The default resource name is `<release>-<chart>`. If the release name
already contains the chart name, the release name is used as-is.
`nameOverride` replaces the chart name in generated names and selectors.
`fullnameOverride` sets the shared resource name. A resource's own
`metadata.name` takes precedence, including in generated references.

## Extra objects

List additional manifests under `extraObjects`. You can use them on their own
or alongside the built-in resources. For a custom resource, install its CRD
and controller first.

This example adds a ConfigMap and a Prometheus Operator `PodMonitor` for the
deployment example's `metrics` port. The ConfigMap keeps the literal braces.
The monitor uses Helm to select pods belonging to this release.

```yaml
extraObjects:
  - apiVersion: v1
    kind: ConfigMap
    metadata:
      name: greeting-template
    data:
      greeting: "Hello, {{ .User }}!"
  - |
    apiVersion: monitoring.coreos.com/v1
    kind: PodMonitor
    metadata:
      name: {{ include "universal.fullname" . }}-metrics
    spec:
      selector:
        matchLabels:
          {{- include "universal.selectorLabels" . | nindent 6 }}
      podMetricsEndpoints:
        - port: metrics
```

- YAML maps pass through without template evaluation. Helm evaluates string
  entries with `tpl`, so use only trusted templates. A string can contain
  multiple YAML documents separated by `---`.
- The chart adds its standard labels and preserves labels you supply.
  Objects without `metadata.name` or `metadata.generateName` get the shared
  resource name.
- Each object needs a unique combination of API version, kind, namespace
  and name. The chart also checks for conflicts with enabled built-in resources.
