# api

Backend for `sre-vacation-panel` — CRUD over people/vacations/on-call schedules, plus the gap-detection logic that is this platform's actual value.

## Endpoints (v1/v2 — API Gateway + Lambda)

```
POST   /people                     create a person
GET    /people                     list people (filter by squad)

POST   /vacations                  request a vacation
PATCH  /vacations/{id}/approve      approve a pending vacation
PATCH  /vacations/{id}/reject       reject a pending vacation
GET    /vacations?person_id=       list vacations for a person

POST   /oncall-schedules           create a schedule entry
GET    /oncall-schedules?squad=    list schedule for a squad

GET    /coverage-gaps?squad=       list detected gaps for a squad
GET    /coverage-gaps?upcoming=true list gaps in the next N days (alerting use case)

POST   /handoffs                   record a shift handoff
PATCH  /handoffs/{id}/acknowledge   incoming engineer acknowledges the handoff
```

## Gap detection: why it's a scheduled job, not computed on every read

Coverage gaps are **pre-computed and stored** in `coverage_gaps` by a scheduled process, not calculated live on every `GET /coverage-gaps` call. Live computation would mean re-running the overlap query across all squads on every dashboard page load — wasteful given that vacations and schedules don't change every second, and gap alerts (the actually important use case — "warn us 2 weeks before a gap happens") need the detection to run proactively, not only when someone happens to open the dashboard.

- **v1/v2**: a scheduled Lambda (EventBridge cron, every 6 hours) runs the detection query, writes new gaps to `coverage_gaps`, and skips gaps already recorded and still open.
- **v3**: the same logic runs as a **Kubernetes CronJob** on EKS instead of a Lambda — see ADR-005 for why that move happened specifically for this worker and not for the request-handling endpoints above, which remain simple, stateless CRUD better suited to serverless.

## Structure

```
api/
├── README.md
└── lambda/
    ├── people-handler/
    ├── vacations-handler/
    ├── oncall-handler/
    ├── gap-detector/          # scheduled — becomes a K8s CronJob in v3 (platform/)
    └── handoffs-handler/
```

## Why Lambda for CRUD endpoints, containerized for the gap detector

The CRUD endpoints are stateless, short-lived, and traffic-driven by actual user requests — a good fit for Lambda's per-invocation model. The gap detector is fundamentally different: it's a scheduled batch job that scans across all squads and needs predictable, longer execution without the 15-minute Lambda ceiling becoming a constraint as the number of squads/schedules grows. Moving specifically this worker to a Kubernetes CronJob (v3) decouples its execution model from the request-handling API's — see ADR-005.

## Non-functional requirements

- Vacation approval requires a role check (`approver` or `admin` — see ADR-002 in `docs/adrs/` for the auth model) — a person cannot self-approve their own vacation request.
- Every gap detection run is logged with a run ID and the count of new/resolved gaps, so a sudden spike in detected gaps (e.g., a bug in the query) is visible in logs before it becomes a flood of false alerts.

## Status

🚧 Endpoint contracts and gap-detection logic defined above. Lambda implementations are not yet written — see root README status table.
