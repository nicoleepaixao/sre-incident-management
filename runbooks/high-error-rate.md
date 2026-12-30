# Runbook: High Error Rate

**Alert:** `HighErrorRate`
**Severity:** P1 (>10% 5xx) / P2 (>5% 5xx) / P3 (>1% 5xx)
**Service:** production-critical / production-warning

---

## Symptoms

- Elevated HTTP 5xx error rate
- Users reporting failures
- SLO burn rate alert firing

---

## Diagnosis Steps

### 1. Confirm the error rate

```bash
# Check ingress controller metrics (NGINX example). The controller only exposes them when
# started with --enable-metrics=true (Helm value controller.metrics.enabled=true)
kubectl exec -n ingress-nginx deploy/ingress-nginx-controller -- \
  curl -s localhost:10254/metrics | grep nginx_ingress_controller_requests

# Or query Prometheus directly
# rate(http_requests_total{status=~"5.."}[5m]) / rate(http_requests_total[5m])
```

### 2. Identify the affected service

```bash
# Check which backend is returning errors
kubectl logs -l app.kubernetes.io/name=ingress-nginx -n ingress-nginx --tail=100 | grep " 5[0-9][0-9] "

# Check service endpoints
kubectl get endpoints <service-name> -n <namespace>
```

### 3. Check the application pods

```bash
# Pod status
kubectl get pods -n <namespace> -l app=<app-name>

# Application logs
kubectl logs -l app=<app-name> -n <namespace> --tail=100

# Check for OOM or restarts
kubectl get pods -n <namespace> -o wide | grep -E "CrashLoop|Error|OOM"
```

### 4. Check dependencies

```bash
# Database connectivity
kubectl exec -n <namespace> deploy/<app-name> -- \
  curl -sf http://localhost:<health-port>/health || echo "Health check failed"

# External service dependencies
kubectl logs -l app=<app-name> -n <namespace> --tail=200 | grep -i "timeout\|connection refused\|ECONNREFUSED"
```

### 5. Check recent changes

```bash
# Recent deployments
kubectl rollout history deployment/<app-name> -n <namespace>

# Recent config changes
kubectl get events -n <namespace> --sort-by='.lastTimestamp' | tail -20
```

---

## Resolution

### If caused by a recent deployment

```bash
kubectl rollout undo deployment/<app-name> -n <namespace>
```

### If a dependency is down

- Check the dependency's status page or health endpoint
- If it's an internal service, check its pods and logs
- Enable circuit breaker or fallback if available

### If pods are crashing

- Follow the [Pod CrashLoopBackOff runbook](./pod-crashloop.md)

### If the service is overloaded

```bash
# Check HPA
kubectl get hpa -n <namespace>

# Manually scale if HPA is not responding fast enough
kubectl scale deployment/<app-name> -n <namespace> --replicas=<count>
```

---

## Post-Resolution

- Verify error rate returns to baseline
- Check SLO dashboard for remaining error budget
- Monitor for 30 minutes
- File a P1/P2 post-incident review if the error rate exceeded 10%
