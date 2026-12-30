# Runbook: High CPU Usage

**Alert:** `HighCpuUsage`
**Severity:** P3 (P2 if sustained >95% for 10+ minutes)
**Service:** production-warning / production-critical

---

## Symptoms

- Alert: CPU usage above 85% for 5+ minutes on a node or pod
- Degraded response times
- Possible pod throttling

---

## Diagnosis Steps

### 1. Identify the affected resource

```bash
# Check node CPU
kubectl top nodes

# Check pod CPU on the affected node
kubectl top pods --all-namespaces --sort-by=cpu | head -20
```

### 2. Check if it's a single pod or node-wide

```bash
# Get pods on the specific node
kubectl get pods --all-namespaces --field-selector spec.nodeName=<node-name>

# Describe the node for resource pressure
kubectl describe node <node-name> | grep -A5 "Conditions"
```

### 3. Inspect the high-CPU pod

```bash
# Check pod resource requests/limits
kubectl describe pod <pod-name> -n <namespace> | grep -A5 "Limits\|Requests"

# Check recent logs for errors or loops
kubectl logs <pod-name> -n <namespace> --tail=100
```

### 4. Check for recent deployments

```bash
# Recent rollouts that may have introduced the issue
kubectl rollout history deployment/<deployment-name> -n <namespace>
```

---

## Resolution

### If a single pod is consuming excessive CPU

```bash
# Restart the pod
kubectl delete pod <pod-name> -n <namespace>

# If it recurs, check for code-level issues (infinite loops, missing pagination)
# Roll back if caused by a recent deployment
kubectl rollout undo deployment/<deployment-name> -n <namespace>
```

### If the node is overloaded

```bash
# Cordon the node to prevent new scheduling
kubectl cordon <node-name>

# Drain if necessary (moves pods to other nodes)
kubectl drain <node-name> --ignore-daemonsets --delete-emptydir-data
```

### If cluster-wide

- Check HPA (Horizontal Pod Autoscaler) status: `kubectl get hpa --all-namespaces`
- Verify cluster autoscaler is running and can provision new nodes
- Review resource requests — pods may be under-requesting CPU

---

## Post-Resolution

- Verify CPU returns to normal: `kubectl top nodes`
- Check application health endpoints
- Update resource requests/limits if they were misconfigured
- Create a Jira ticket if a code fix is needed
