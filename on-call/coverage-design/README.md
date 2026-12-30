# sre-vacation-panel

> **Design only.** This describes a coverage panel that is not implemented in this repository.

## What is it

A coverage visibility platform for SRE and on-call teams. It tracks who is on vacation, who is on-call, and — the part that actually matters — automatically detects **coverage gaps**: windows of time where no one is scheduled to respond if something breaks. It also manages the handoff record between outgoing and incoming on-call engineers, so context isn't lost at the shift boundary.

## The problem this solves

On-call schedules and vacation requests are usually tracked in two different places (a calendar tool and a scheduling tool) that don't talk to each other. A team can end up with nobody on-call during a week where the only two people who know a system well are both on vacation — and nobody notices until an incident happens at 2am with no clear owner. This platform closes that gap by modeling vacations and on-call schedules against the same data, so a coverage gap is a computed fact, not something someone has to remember to cross-check manually.

## Domain model

```
people            — engineer identity, squad, role
vacations         — person, date range, approval status
oncall_schedules  — person, date range, squad, rotation order
coverage_gaps     — computed: date ranges where oncall_schedules
                    has no active person for a squad
handoffs          — outgoing person, incoming person, timestamp,
                    context notes, acknowledged_at
```

A coverage gap isn't a manual flag — it's derived by comparing `oncall_schedules` against `vacations` and against schedule continuity itself (a squad with no one rostered at all for a period is also a gap). This is the core business logic of the platform, not a side feature.

## Architecture

The platform is organized as independent modules, each owning one concern, the way a platform team would split ownership in a real organization:

```
sre-vacation-panel/
├── frontend/            # static SPA — schedule visibility, gap alerts
├── api/                 # backend: CRUD + gap-detection logic
├── database/            # relational schema, migrations
├── infra/               # Terraform for all AWS resources
├── platform/            # Kubernetes manifests + GitOps delivery
├── pipelines/            # CI/CD — app and infra
└── adrs/           # architectural decisions
```

### Architecture evolution

The platform has gone through three concrete phases, each documented and still fully functional — nothing here was thrown away when the next phase started:

| Phase | What it means | Where |
|---|---|---|
| **v1 — Direct AWS** | Frontend, API and database provisioned directly (console/CLI-documented), first working end-to-end flow | `frontend/`, `api/`, `database/` |
| **v2 — Infrastructure as Code** | Every v1 resource re-expressed as Terraform, multi-environment support, automated infra pipeline | `infra/` |
| **v3 — Platform (Kubernetes + GitOps)** | API and gap-detection worker moved to EKS, continuous delivery via Argo CD | `platform/` |

v1 and v2 are not legacy — the frontend and database layers still run exactly as defined in those phases. v3 specifically evolved the API's *compute* layer from Lambda to a containerized service on EKS, because the gap-detection worker benefits from being a long-running scheduled process rather than a stateless function (see ADR-005).

## Stack

- **Frontend**: CloudFront + S3 (Origin Access Control), Route 53, ACM
- **API (v1/v2)**: API Gateway + Lambda
- **API (v3)**: containerized service on EKS, same business logic, different compute model
- **Database**: RDS (PostgreSQL), VPC with public/private subnets
- **IaC**: Terraform, with Workspaces for environment separation (dev/staging/prod)
- **CI/CD**: GitHub Actions (app + infra), Argo CD (GitOps delivery on EKS)
- **Platform**: Amazon EKS, Kubernetes CronJob for scheduled gap detection

## Quick Start

```bash
git clone https://github.com/nicoleepaixao/sre-vacation-panel
cd sre-vacation-panel
```

See each module's own README for setup:
- [`frontend.md`](./frontend.md)
- [`api.md`](./api.md)
- [`database.md`](./database.md)
- [`infra.md`](./infra.md)
- [`platform.md`](./platform.md)

## Status

| Module | Status |
|---|---|
| frontend | 🚧 Architecture defined |
| api | 🚧 Architecture defined |
| database | 🚧 Schema defined |
| infra (Terraform) | 🚧 Module skeleton defined |
| platform (EKS/GitOps) | 🚧 Architecture defined |
