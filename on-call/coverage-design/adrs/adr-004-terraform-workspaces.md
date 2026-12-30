# ADR-004 — Terraform Workspaces vs separate root modules per environment

## Context

The platform needs dev/staging/prod environments with the same infrastructure shape but different sizing (RDS instance class, Lambda concurrency) and isolation (separate databases, no shared state).

## Decision

Use **Terraform Workspaces** with per-environment `.tfvars` files, backed by a single set of module definitions.

## Alternatives discarded

- **Separate root module directory per environment** (copy-pasted `main.tf` per env): rejected — a change to shared logic (e.g., the RDS module's backup retention default) would need to be manually replicated across every environment's copy, with real risk of environments drifting apart from simple human error in keeping copies in sync.

## Trade-off accepted

All workspaces share a single backend configuration, concentrating backend misconfiguration risk in one place rather than spreading it across independent configs. Accepted because the infrastructure pipeline (see `infra/README.md`) is the only path allowed to run `apply` — a human never runs Terraform directly against a workspace, which removes the most likely source of that risk (someone applying against the wrong workspace by mistake from a local terminal).
