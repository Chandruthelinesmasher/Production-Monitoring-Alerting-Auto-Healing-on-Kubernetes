# Failure Drills

These drills break the app on purpose to show that healing and alerting work. Run them only against a test cluster.

```bash
APP=http://$(kubectl get svc sre-app-service -n app -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
```

## 1. Lose a pod

```bash
kubectl delete pod -n app "$(kubectl get pod -n app -l app=sre-app -o jsonpath='{.items[0].metadata.name}')"
kubectl get pods -n app -w
```

**Expected:** a replacement pod starts at once, and the other replica keeps serving.

## 2. Crash the process

```bash
kubectl exec -n app deploy/sre-app -- kill 1
kubectl get pods -n app -w
```

**Expected:** the same pod stays and its `RESTARTS` count goes up by one. More than two restarts within 15 minutes fires `SreAppPodRestarting`.

## 3. Cause errors

```bash
for i in $(seq 150); do curl -s -o /dev/null -w '%{http_code}\n' "$APP/error"; sleep 5; done
```

**Expected:** responses change from 500 to 503 as each pod's circuit breaker opens. `SreAppHighErrorRate` fires after 5 to 10 minutes. Pods do **not** restart, because the probes keep passing.

## 4. Overload the app

```bash
bash scripts/load-test.sh "$APP" 300 10
kubectl get hpa,pods -n app -w   # in a second terminal
```

**Expected:** CPU passes the 50% target and the HPA adds pods, up to 6. It removes them about 5 minutes after the load stops.

## Incident record template

Copy this for real incidents and drill results.

```text
Date and duration:
Impact:
How it was detected:
Timeline:
Root cause:
What fixed it:
Follow-up actions:
```
