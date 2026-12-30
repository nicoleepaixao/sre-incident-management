# ADR-001 — PostgreSQL (RDS) vs a document store for the domain model

## Context

The core value of this platform is coverage gap detection, which is fundamentally a set of date-range overlap comparisons across people, vacations, and on-call schedules.

## Decision

Use **RDS PostgreSQL** as the primary datastore for all domain entities (`people`, `vacations`, `oncall_schedules`, `coverage_gaps`, `handoffs`).

## Alternatives discarded

- **DynamoDB**: range-overlap queries (does this vacation overlap this schedule window?) aren't a natural fit for DynamoDB's key-value/single-table access patterns without either duplicating data across GSIs shaped for every query angle or pulling broad result sets into application code to filter — pushing complexity into the app that PostgreSQL's range types and query planner handle natively.
- **A document store (e.g., MongoDB-style)**: would need either denormalized documents (a vacation embedding schedule data that changes independently, or vice versa) or application-level joins across collections — again recreating what a relational join already does, with none of the transactional consistency guarantees.

## Trade-off accepted

RDS requires VPC networking, connection management, and operational overhead (backups, patching windows) that a fully managed NoSQL option might reduce. Accepted because the query patterns this platform's core feature depends on are precisely what a relational engine is built for, and the operational overhead is bounded and well-understood at this data volume (a handful of squads, not internet-scale traffic).
