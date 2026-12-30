# On-Call Handbook

## Responsibilities

The on-call engineer is the first responder for production incidents during their rotation. Core responsibilities:

- **Acknowledge** alerts within the defined SLA for each priority level
- **Triage** incidents — determine severity, impact, and whether escalation is needed
- **Communicate** status updates in the incident Slack channel
- **Resolve or escalate** — fix the issue or escalate to the appropriate team/person
- **Document** actions taken during the incident for post-incident review
- **Hand off** unresolved incidents to the next on-call with full context

You are not expected to fix everything alone. You are expected to own the response process.

---

## Priority Definitions

| Priority | Description | Response Time | Examples | Escalation |
|----------|-------------|---------------|----------|------------|
| **P1** | Critical — full outage or data loss | 5 min ack | Production down, data corruption, security breach | Immediate: primary → secondary (15min) → manager (30min). Loop 3x. |
| **P2** | High — major feature degraded | 5 min ack | Payment processing failing, auth service down, >10% error rate | Same as P1 |
| **P3** | Medium — partial degradation | 30 min ack | Elevated latency, non-critical service degraded, disk >85% | Primary (30min) → manager (2h). Loop 2x. |
| **P4** | Low — minor issue | Next business day | Certificate expiring in 30 days, non-critical pod restart, cosmetic bug | Primary on-call, next business day |
| **P5** | Informational — no user impact | Next business day | Log noise, minor config drift, dependency update available | Primary on-call, next business day |

---

## Escalation Procedures

### P1-P2 (Critical / High)

1. Alert fires → primary on-call is paged
2. **5 minutes** — if not acknowledged, escalates to secondary on-call
3. **15 minutes** — if still unacknowledged, escalates to manager
4. **30 minutes** — if unresolved, manager is paged again. Loops 3 times.
5. P1 triggers the **P1 Incident Response Play**: auto-adds all responders and notifies the team Slack channel

### P3 (Medium)

1. Alert fires → primary on-call is paged
2. **30 minutes** — if not acknowledged, escalates to manager
3. **2 hours** — if unresolved, manager is paged again. Loops 2 times.

### P4-P5 (Low / Informational)

1. Alert fires → primary on-call is notified (low urgency)
2. Handled during next business day — no after-hours paging

---

## Handoff Procedure

At the end of each rotation:

1. **Review open incidents** — ensure all are resolved or have a clear owner
2. **Write a handoff note** in the #oncall-handoff Slack channel:
   - Active incidents and their status
   - Ongoing issues to watch
   - Any temporary workarounds in place
   - Maintenance windows scheduled
3. **Sync with the incoming on-call** — 15-minute call or async message
4. **Update PagerDuty** — confirm the schedule rotation happened correctly

Template:

```
## On-Call Handoff — [Date]

**Outgoing:** @name
**Incoming:** @name

### Active Incidents
- INC-1234: Brief description — status

### Watch Items
- Service X has elevated latency since Tuesday — monitoring

### Scheduled Maintenance
- 2025-06-15 02:00-06:00 — Infrastructure maintenance window

### Notes
- Runbook for high-cpu was updated with new threshold
```

---

## Post-Incident Review

Every P1 and P2 incident requires a post-incident review (PIR). P3 incidents get a PIR if they recur within 30 days.

### Timeline

| Step | When | Owner |
|------|------|-------|
| Incident resolved | T+0 | On-call engineer |
| Initial timeline written | T+24h | On-call engineer |
| PIR meeting scheduled | T+48h | Engineering manager |
| PIR document completed | T+5 business days | Incident commander |
| Action items tracked | T+5 business days | Engineering manager |

### PIR Document Structure

1. **Summary** — one paragraph describing what happened
2. **Impact** — users affected, duration, revenue impact
3. **Timeline** — minute-by-minute from detection to resolution
4. **Root cause** — what actually broke and why
5. **Contributing factors** — what made detection/resolution slower
6. **Action items** — concrete tasks with owners and deadlines
7. **Lessons learned** — what went well, what didn't

### Rules

- PIRs are **blameless** — focus on systems, not individuals
- Every PIR must produce at least one action item
- Action items are tracked in Jira and reviewed weekly
- PIR documents are stored in the team knowledge base
