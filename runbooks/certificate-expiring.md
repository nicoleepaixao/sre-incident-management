# Runbook: Certificate Expiring

**Alert:** `CertificateExpiringSoon`
**Severity:** P3 (>7 days) / P2 (<7 days) / P1 (<24 hours)
**Service:** production-warning / production-critical

---

## Symptoms

- Alert indicating a TLS certificate expires within N days
- If expired: HTTPS errors, connection refused, browser warnings

---

## Diagnosis Steps

### 1. Identify the certificate

```bash
# Check cert-manager certificates
kubectl get certificates --all-namespaces
kubectl describe certificate <cert-name> -n <namespace>
```

### 2. Check certificate expiry

```bash
# From the cluster
kubectl get secret <tls-secret-name> -n <namespace> -o jsonpath='{.data.tls\.crt}' | \
  base64 -d | openssl x509 -noout -dates

# From outside — check a domain directly
echo | openssl s_client -connect <domain>:443 -servername <domain> 2>/dev/null | \
  openssl x509 -noout -dates
```

### 3. Check cert-manager logs

```bash
kubectl logs -l app=cert-manager -n cert-manager --tail=50
```

### 4. Check if renewal is failing

```bash
kubectl get certificaterequests --all-namespaces
kubectl get orders --all-namespaces
kubectl get challenges --all-namespaces
# Look for failed challenges — usually DNS or HTTP validation issues
```

---

## Resolution

### cert-manager is installed and renewal is stuck

```bash
# Delete the old CertificateRequest to trigger a new one
kubectl delete certificaterequest <name> -n <namespace>

# Force renewal with the cert-manager CLI. Do not delete the TLS secret:
# the site would have no certificate until the new one is issued
cmctl renew <cert-name> -n <namespace>

# Watch for the new certificate
kubectl get certificates -n <namespace> --watch
```

### DNS challenge failing

- Verify DNS credentials (Route53 IAM role, CloudFlare API token)
- Check that the DNS zone is correct in the ClusterIssuer/Issuer
- Verify the TXT record can be created: `dig _acme-challenge.<domain> TXT`

### HTTP challenge failing

- Verify the ingress is routing `/.well-known/acme-challenge/` correctly
- Check that port 80 is open and reachable from the internet
- Verify the challenge solver pod is running

### Manual renewal (no cert-manager)

```bash
# Generate a new CSR and key
openssl req -new -newkey rsa:2048 -nodes -keyout tls.key -out tls.csr -subj "/CN=<domain>"

# Submit to your CA and get the new certificate, then update the secret
kubectl create secret tls <tls-secret-name> -n <namespace> \
  --cert=tls.crt --key=tls.key --dry-run=client -o yaml | kubectl apply -f -

# Restart the ingress controller to pick up the new cert
kubectl rollout restart deployment/<ingress-controller> -n <ingress-namespace>
```

---

## Post-Resolution

- Verify the new certificate: `kubectl get certificate <name> -n <namespace>` — should show `Ready: True`
- Test HTTPS access to the domain
- Confirm the new expiry date is correct
- If cert-manager was misconfigured, fix the Issuer/ClusterIssuer to prevent recurrence
