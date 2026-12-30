# Runbook: Pod CrashLoopBackOff

**Alert:** `PodCrashLoopBackOff`
**Severity:** P2 (critical service) / P3 (non-critical)
**Service:** production-critical / production-warning

---

## Symptoms

- Pod status shows `CrashLoopBackOff`
- Container repeatedly starts and crashes
- Exponential backoff between restart attempts

---

## Diagnosis Steps

### 1. Identify the crashing pod

```bash
# A crash-looping pod can still be in phase Running, so filter by the STATUS column.
# Between two restarts the same pod shows Error instead of CrashLoopBackOff
kubectl get pods --all-namespaces | grep -E "CrashLoopBackOff|Error"
```

### 2. Check pod events

```bash
kubectl describe pod <pod-name> -n <namespace>
# Look for: OOMKilled, ImagePullBackOff, failed liveness probe, exit codes
```

### 3. Check container logs

```bash
# Current crash attempt
kubectl logs <pod-name> -n <namespace>

# Previous crash (most useful). If the old container was already removed, wait for the next restart
kubectl logs <pod-name> -n <namespace> --previous
```

### 4. Check exit code

| Exit Code | Meaning |
|-----------|---------|
| 0 | Success (shouldn't crash-loop — check restart policy) |
| 1 | Application error |
| 137 | OOMKilled (SIGKILL) |
| 139 | Segfault (SIGSEGV) |
| 143 | Graceful termination (SIGTERM) |

### 5. Check recent changes

```bash
# Recent deployments
kubectl rollout history deployment/<deployment-name> -n <namespace>

# Check if ConfigMap or Secret changed
kubectl get configmap <name> -n <namespace> -o yaml
# For a Secret, look at when it changed and never print its content
kubectl get secret <name> -n <namespace> --show-managed-fields \
  -o jsonpath='{.metadata.managedFields[*].time}'
```

---

## Resolution

### OOMKilled (exit code 137)

```bash
# Increase memory limits
kubectl edit deployment/<deployment-name> -n <namespace>
# Or update the Helm values / Kustomize overlay and redeploy
```

### Application error (exit code 1)

- Review logs from `--previous` for the root cause
- Check if a config change or dependency is missing
- Roll back if caused by a recent deployment:

```bash
kubectl rollout undo deployment/<deployment-name> -n <namespace>
```

### Failed health checks

```bash
# Check probe configuration
kubectl get deployment <deployment-name> -n <namespace> -o yaml | grep -A10 "livenessProbe\|readinessProbe"
```

- Verify the health endpoint is responding
- Adjust probe thresholds if the app needs more startup time

---

## Post-Resolution

- Confirm pod is `Running` and `Ready`
- Check application logs for healthy startup
- Monitor for 15 minutes to ensure stability
- File a ticket if memory limits need permanent adjustment
