# ADR-005 — Moving the gap detector from Lambda to a Kubernetes CronJob

## Context

The gap-detection worker started as a Lambda triggered by an EventBridge schedule (every 6 hours). As the platform is designed to scale to more squads and longer scheduling horizons, the detection query's execution time and resource needs grow with the data volume it scans, not with request traffic — a fundamentally different scaling axis than the CRUD endpoints.

## Decision

Move the gap-detection worker specifically to a **Kubernetes CronJob** running on EKS, defined in `platform/k8s-manifests/gap-detector-cronjob.yaml`. The CRUD endpoints (`people`, `vacations`, `oncall-schedules`, `handoffs`) remain on Lambda — this is not a full migration off serverless, it's a targeted move for one workload whose execution profile no longer fits the platform it started on.

## Alternatives discarded

- **Keep it on Lambda indefinitely, raise timeout/memory as needed**: viable at small scale, but Lambda's 15-minute execution ceiling becomes a real constraint as the number of squads and schedule history grows, and cold starts on a job that runs only every 6 hours mean paying that latency penalty on every single run with no way to keep it warm cheaply.
- **Move the CRUD endpoints to Kubernetes too, for consistency**: rejected — the CRUD endpoints have a request-driven, traffic-shaped execution profile that Lambda handles well and cheaply at this traffic level. Moving them would add operational surface (a Deployment, Service, Ingress, scaling config) without solving a problem that actually exists for that workload.

## Trade-off accepted

The platform now has two different compute models to operate (Lambda for CRUD, Kubernetes for the scheduled worker) instead of one uniform model — slightly more operational surface area. Accepted because forcing a single compute model onto workloads with genuinely different execution profiles (short-request-response vs. scheduled-batch-scan) would optimize for architectural uniformity over what each workload actually needs.
