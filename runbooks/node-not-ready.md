# Runbook: Node Not Ready

**Alert:** `KubeNodeNotReady`
**Severity:** P2 (if multiple nodes) / P3 (single node with capacity)
**Service:** production-critical / production-warning

---

## Symptoms

- Node status shows `NotReady`
- Pods on the node may be evicted or stuck in `Terminating`
- Cluster capacity reduced

---

## Diagnosis Steps

### 1. Identify affected nodes

```bash
kubectl get nodes
kubectl get nodes -o wide | grep NotReady
```

### 2. Check node conditions

```bash
kubectl describe node <node-name> | grep -A20 "Conditions"
# Look for: MemoryPressure, DiskPressure, PIDPressure, NetworkUnavailable
```

### 3. Check kubelet status

```bash
# SSH into the node (or use SSM for AWS)
systemctl status kubelet
journalctl -u kubelet --since "30 minutes ago" --no-pager | tail -50
```

### 4. Check system resources on the node

```bash
# Disk space
df -h

# Memory
free -h

# Running processes
top -bn1 | head -20
```

### 5. Check cloud provider status

```bash
# AWS — check instance status
aws ec2 describe-instance-status --instance-ids <instance-id>

# Check if the instance was terminated by ASG
aws autoscaling describe-scaling-activities --auto-scaling-group-name <asg-name> --max-items 5
```

---

## Resolution

### Kubelet not running

```bash
# Restart kubelet
systemctl restart kubelet

# Check if it recovers
kubectl get nodes --watch
```

### Disk pressure

```bash
# Clean up unused images and containers
crictl rmi --prune
journalctl --vacuum-size=500M

# Check for large log files
du -sh /var/log/* | sort -rh | head -10
```

### Memory pressure

- Check for pods without memory limits consuming all node memory
- Cordon and drain the node, then investigate:

```bash
kubectl cordon <node-name>
kubectl drain <node-name> --ignore-daemonsets --delete-emptydir-data
```

### Node unreachable (cloud provider issue)

- Check cloud provider console for instance health
- If the instance is terminated, verify the autoscaler replaces it
- If stuck, terminate it and let the ASG replace it. **This cannot be undone:** check the instance id and that it belongs to an ASG first:

```bash
aws ec2 terminate-instances --instance-ids <instance-id>
```

---

## Post-Resolution

- Verify node returns to `Ready`: `kubectl get nodes`
- Check that pods are rescheduled: `kubectl get pods --all-namespaces -o wide | grep <node-name>`
- Monitor cluster capacity for 30 minutes
- Review if node autoscaling thresholds need adjustment
