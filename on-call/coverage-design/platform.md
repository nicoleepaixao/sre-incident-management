# platform

The Kubernetes/GitOps evolution of `sre-vacation-panel`'s compute layer, running on **Amazon EKS**.

## What moved here, and what didn't

Only the **gap-detection worker** and, optionally, the API's CRUD handlers move to EKS in this phase. The frontend (CloudFront/S3) and database (RDS) are unaffected — this phase is specifically about the compute layer's execution model, not a full platform rewrite.

- **Gap detector**: moves from a scheduled Lambda to a **Kubernetes CronJob**. See ADR-005 for the reasoning — the short version is that as the number of squads and schedules grows, a batch job with predictable, potentially longer execution time is a better fit for a container with a defined resource request/limit than for a Lambda bounded by a 15-minute ceiling and cold-start variance.
- **API CRUD handlers**: optionally containerized and deployed as a Deployment + Service behind an ALB Ingress, if the team decides the Lambda cold-start latency on the dashboard's live endpoints becomes noticeable at higher usage. This is a deliberate *option*, not a forced migration — Lambda remains perfectly adequate for low-to-moderate CRUD traffic.

## GitOps delivery

**Argo CD** watches this repository's `platform/k8s-manifests/` directory (or a Helm chart, if the manifests grow complex enough to warrant templating) and syncs the cluster state to match what's committed — no `kubectl apply` run by hand against the cluster outside of initial bootstrap.

```
platform/
├── README.md
├── k8s-manifests/
│   ├── gap-detector-cronjob.yaml
│   ├── api-deployment.yaml       # optional, see above
│   ├── api-service.yaml
│   └── api-ingress.yaml
└── argocd/
    └── application.yaml           # Argo CD Application resource pointing at this repo
```

## Why EKS and not a simpler container host (ECS)

The gap detector's CronJob semantics, resource requests/limits, and the option to later add other scheduled or event-driven workloads (e.g., a future notification worker) fit Kubernetes' primitives directly. ECS Scheduled Tasks could achieve the CronJob-equivalent behavior, but choosing EKS here is also deliberate exposure to the same platform primitives used elsewhere across this portfolio (see `k8s-*` projects) — consistent tooling across projects that operate similar workloads, rather than a one-off ECS Scheduled Task pattern used nowhere else.

## Status

🚧 Architecture defined. EKS cluster and Argo CD bootstrap not yet provisioned — see root README status table.
