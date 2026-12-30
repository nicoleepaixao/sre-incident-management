# ADR-002 — Authorization model for vacation approval

## Context

A vacation request needs an approval step, and that approval must not be something the requester can grant themselves — otherwise the approval workflow is decorative.

## Decision

Roles (`engineer`, `approver`, `admin`) are enforced at the API layer: `PATCH /vacations/{id}/approve` and `/reject` check that the caller's role is `approver` or `admin`, **and** that the caller is not the same person as the vacation request's owner, even if they happen to hold the approver role for their own squad.

## Alternatives discarded

- **Role check only, no self-approval check**: rejected — a squad lead who is also an individual contributor could otherwise approve their own vacation request, defeating the purpose of having an approval step at all.
- **No roles, any authenticated user can approve any request**: rejected outright — this removes the approval workflow's only actual function (a second person confirming coverage is still viable during the requested period).

## Trade-off accepted

Squads with only one `approver`-role person now have no one who can approve that person's own vacation — this is a real edge case, not a hypothetical. Accepted as a forcing function: it surfaces a genuine organizational gap (a squad needs at least two people who can approve coverage decisions) rather than papering over it with a technical workaround that would let a single point of approval override the safeguard.
