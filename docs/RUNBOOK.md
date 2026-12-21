# Runbook

## Access

```bash
az aks get-credentials --resource-group rg-sre-monitoring-dev --name aks-sre-monitoring-dev

kubectl port-forward -n monitoring svc/monitoring-grafana 3000:80
kubectl port-forward -n monitoring svc/monitoring-kube-prometheus-prometheus 9090
kubectl port-forward -n monitoring svc/monitoring-kube-prometheus-alertmanager 9093
```

The Grafana user is `admin`. To get the password:

```bash
kubectl get secret grafana-admin -n monitoring -o jsonpath='{.data.admin-password}' | base64 -d
```

## First look

```bash
kubectl get pods,hpa -n app
kubectl get events -n app --sort-by=.lastTimestamp | tail -20
kubectl logs -n app -l app=sre-app --tail=50
```

## Alerts

### SreAppDown

Prometheus has no healthy app target, so users are probably affected.

1. Run `kubectl get pods -n app`.
2. `ImagePullBackOff`: check that the image tag exists in ACR and that the `AcrPull` role assignment is in place.
3. `CrashLoopBackOff`: read `kubectl logs -n app <pod> --previous`. If it began with a deploy, [roll back](#roll-back).
4. `Pending`: `kubectl describe pod -n app <pod>` shows what cannot be scheduled.
5. Pods are `Running`: the app may be fine and only scraping is broken. Check Status > Target health in Prometheus.

### SreAppHighErrorRate

1. Find the failing endpoint in Prometheus:
   `sum by (endpoint) (rate(http_errors_by_endpoint{namespace="app"}[5m]))` (this metric also counts 4xx)
2. Look for `"level":"error"` in the logs.
3. Many 503s mean the circuit breaker is open. It opens after 5 consecutive errors and tries again after 60 seconds, so find the original 500s.
4. If it began with a deploy, [roll back](#roll-back).

### SreAppHighLatency

1. Run `kubectl top pods -n app`. Pods near 200m CPU are being throttled by their limit.
2. Check with `kubectl get hpa -n app` that the autoscaler is adding pods.
3. This value covers each pod's last 10,000 requests, so it can stay high after the problem has ended.

### SreAppPodRestarting

1. Run `kubectl describe pod -n app <pod>` and read **Last State**.
2. `OOMKilled`: memory passed the 256Mi limit. Look for a leak before raising it.
3. `Liveness probe failed` in the events: the process stopped responding.
4. Any other exit: read `kubectl logs -n app <pod> --previous`.

### SreAppHpaAtMax

1. Decide whether the traffic is real by checking `sum(rate(http_requests_total{namespace="app"}[5m]))`.
2. If it is, raise `maxReplicas` in `k8s/app/hpa.yaml`, and check that the node pool has room.

## Roll back

```bash
kubectl rollout undo deployment/sre-app -n app
kubectl rollout status deployment/sre-app -n app
```

Then revert the commit on `main`. Otherwise the next pipeline run deploys it again.
