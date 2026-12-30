# database

Relational schema for `sre-vacation-panel`, running on **RDS PostgreSQL**.

## Why relational, not a document/NoSQL store

Coverage gap detection is fundamentally a set of date-range overlap queries across `people`, `vacations`, and `oncall_schedules` — the kind of query relational databases are built for (range joins, `NOT EXISTS` subqueries, window functions for continuity checks). Modeling this in a document store would mean either denormalizing schedules into vacation records (duplicating data that changes independently) or doing the overlap logic in application code across multiple fetched documents — both worse than letting PostgreSQL's query planner handle range overlaps natively.

## Schema

```sql
CREATE TABLE people (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  email TEXT UNIQUE NOT NULL,
  squad TEXT NOT NULL,
  role TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE vacations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  person_id UUID NOT NULL REFERENCES people(id),
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT valid_range CHECK (end_date >= start_date)
);

CREATE TABLE oncall_schedules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  person_id UUID NOT NULL REFERENCES people(id),
  squad TEXT NOT NULL,
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  rotation_order INT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT valid_range CHECK (end_date >= start_date)
);

CREATE TABLE coverage_gaps (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  squad TEXT NOT NULL,
  gap_start DATE NOT NULL,
  gap_end DATE NOT NULL,
  reason TEXT NOT NULL, -- 'no_schedule' | 'scheduled_person_on_vacation'
  detected_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  resolved_at TIMESTAMPTZ
);

CREATE TABLE handoffs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  outgoing_person_id UUID NOT NULL REFERENCES people(id),
  incoming_person_id UUID NOT NULL REFERENCES people(id),
  squad TEXT NOT NULL,
  context_notes TEXT,
  handed_off_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  acknowledged_at TIMESTAMPTZ
);

CREATE INDEX idx_vacations_person_range ON vacations (person_id, start_date, end_date);
CREATE INDEX idx_oncall_squad_range ON oncall_schedules (squad, start_date, end_date);
```

## Gap detection query (core business logic)

A gap exists for a squad/date range when either:
1. No `oncall_schedules` row covers that date for the squad (`no_schedule`), or
2. The scheduled person has an **approved** vacation overlapping that date (`scheduled_person_on_vacation`).

```sql
-- simplified: days where the scheduled on-call person is on approved vacation
SELECT os.squad, os.start_date, os.end_date, os.person_id
FROM oncall_schedules os
JOIN vacations v ON v.person_id = os.person_id
  AND v.status = 'approved'
  AND v.start_date <= os.end_date
  AND v.end_date >= os.start_date;
```

The full detection logic (including `no_schedule` gaps and merging overlapping gap windows) lives in `api/lambda/gap-detector` (v1/v2) and the equivalent containerized worker in `platform/` (v3) — see ADR-005 for why this moved from a Lambda to a scheduled Kubernetes job.

## Migrations

Schema changes are applied via versioned SQL migration files (not tracked yet — see status below). Each phase (v1 direct-AWS, v2 Terraform-managed RDS) uses the same schema; only the provisioning method of the RDS instance itself changed, not the data model.

## Status

🚧 Schema defined above, not yet applied to a live RDS instance. Migration tooling (e.g., `sqitch` or plain versioned `.sql` files run by the pipeline) is not yet chosen — see `docs/adrs/` once that decision is made.
