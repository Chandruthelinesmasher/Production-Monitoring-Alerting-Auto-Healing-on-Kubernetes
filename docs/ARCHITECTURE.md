# Architecture

![Architecture diagram](architecture.png)

## Components

| Component | Defined in | Role |
|---|---|---|
| Resource group, ACR, AKS | `terraform/` | Infrastructure. AKS pulls from ACR through the `AcrPull` role, with no registry password |
| Node.js app | `app/` | Serves the dashboard page, health probes and `/metrics` |
| Deployment, Service, HPA | `k8s/app/` | Runs 2 to 6 replicas behind an Azure load balancer |
| Prometheus, Grafana, Alertmanager | `k8s/monitoring/` | Installed with the kube-prometheus-stack Helm chart |
| Pipeline | `.github/workflows/` | Terraform, then image build, then deploy |

## How auto-healing works

| Failure | What responds |
|---|---|
| Process exits | The kubelet restarts the container |
| Process hangs | `/live` stops answering and the kubelet restarts the container after 3 failed probes |
| Pod is unhealthy but running | `/ready` returns 503 and the Service stops sending it traffic |
| Pod is deleted or its node is lost | The Deployment creates a replacement |
| CPU averages above 50% of the request | The HPA adds pods, up to 6 |
| Pods do not fit on the nodes | The AKS node pool scales from 2 up to 5 nodes |

Alertmanager notifies people. It does not trigger any of the healing above; Kubernetes does that itself.

## Design decisions

- **Probes skip the rate limiter and circuit breaker.** Otherwise a traffic spike or a run of errors would make healthy pods fail their probes, and Kubernetes would restart them at the worst moment.
- **Liveness and readiness are separate.** `/live` only checks that the process responds. Restarting a pod does not fix a slow dependency, so those problems belong in readiness.
- **Unknown URLs share one metric label, `other`.** Without this, random URLs would create unlimited time series.
- **Images are deployed by commit SHA.** Every build causes a real rollout and can be traced and rolled back.

## Known limitations

- Rate limiting is per client IP and per pod. The Service uses the default traffic policy, so the app may see a node IP instead of the real client, and clients can end up sharing a limit.
- Latency percentiles are calculated in each pod over its last 10,000 requests, not over a time window. They recover slowly after a spike.
- Prometheus and Grafana have no persistent storage, so their data is lost when their pods are replaced.
- The pipeline logs in with a long-lived service principal secret. OIDC federation would remove it.
