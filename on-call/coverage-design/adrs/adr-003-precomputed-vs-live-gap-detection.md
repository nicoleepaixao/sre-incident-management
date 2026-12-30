# ADR-003 — Pre-computed coverage gaps vs live computation on read

## Context

`GET /coverage-gaps` needs to return current gaps quickly, and the platform's actual value depends on proactively alerting on upcoming gaps, not just answering "is there a gap right now" when someone happens to check.

## Decision

Coverage gaps are **computed by a scheduled job** (every 6 hours) and stored in the `coverage_gaps` table. Read endpoints query that table directly — they never run the overlap-detection query live.

## Alternatives discarded

- **Compute gaps live on every `GET /coverage-gaps` call**: rejected — this only surfaces a gap when someone opens the dashboard, which defeats the "warn us before it happens" use case. It also means every dashboard load pays the cost of a cross-table overlap query, wastefully, since vacations/schedules don't change every few seconds.

## Trade-off accepted

Gap data can be up to 6 hours stale (the schedule interval) between detection runs — a vacation approved 5 minutes ago won't immediately show as creating a gap until the next run. Accepted because the operationally meaningful alerting window (weeks ahead of a shift) makes a few hours of staleness irrelevant; this can be tightened by shortening the schedule interval if it ever proves too slow in practice, without changing the architecture.
