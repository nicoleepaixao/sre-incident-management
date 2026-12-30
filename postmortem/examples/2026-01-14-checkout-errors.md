# Post-mortem: checkout returned errors after a connection pool change

This is a fictional example written to show how the full template reads when filled in.

| Field | Value |
|---|---|
| Incident ID | INC-0001 |
| Date | 2026-01-14 |
| Severity | SEV2 |
| Status | Final |
| Author | Example author |
| Incident commander | Example commander |
| Services affected | checkout-api |

## Summary

A configuration change reduced the database connection pool of the checkout API from 50 to 5. At peak traffic requests queued and timed out, and about one in five purchases failed for 34 minutes. Rolling the change back restored the service.

## Impact

| Measure | Value |
|---|---|
| Customers or users affected | about 1,900 people who tried to buy |
| Failed requests or transactions | 21% of checkout requests |
| Duration of customer impact | 34 minutes |
| SLO error budget consumed | 48% of the monthly budget |
| Money, contracts or data at risk | delayed sales, no data loss |

## Detection

The error rate alert fired 9 minutes after the first failures. The alert waits for 5 minutes of errors and the threshold was set for total outages, not for partial ones.

## Timeline

All times in UTC.

| Time | Event | Source |
|---|---|---|
| 17:58 | Pool size change deployed | pipeline log |
| 18:02 | Impact starts as traffic rises | load balancer metrics |
| 18:11 | Error rate alert fires | monitoring |
| 18:13 | On-call engineer acknowledges | pager |
| 18:36 | Change rolled back, errors stop | pipeline log |
| 18:50 | Queue drained, incident resolved | dashboard |

| Metric | Value |
|---|---|
| Time to detect (impact starts to detected) | 9 minutes |
| Time to acknowledge (detected to acknowledged) | 2 minutes |
| Time to mitigate (impact starts to mitigated) | 34 minutes |
| Time to resolve (impact starts to resolved) | 48 minutes |

## Root cause and contributing factors

The pool size meant for a small test environment was applied to production.

### Five whys

1. Why did purchases fail? Requests timed out waiting for a database connection.
2. Why was there no connection? The pool had been reduced to 5.
3. Why did production get that value? Test and production read the same file.
4. Why did review not catch it? The change showed a number with no indication of the environment.
5. Why did the rollout not stop? The pipeline does not check error rate after a deploy.

### Contributing factors

- No load test runs on configuration changes.
- The first 20 minutes went into looking at the database, which was healthy.

## Response

The team first suspected the database. Comparing the incident start with the deploy history pointed to the change, and the rollback took 3 minutes.

## What went well

- The rollback was one command and worked first time.

## What went wrong

- The alert was slow for a partial failure.
- Recent deploys were not visible on the dashboard.

## Where we got lucky

- The change shipped before the daily peak, not during it.

## Action items

| Action | Type | Owner | Due date | Ticket |
|---|---|---|---|---|
| Separate configuration files per environment | prevent | checkout team | 2026-01-23 | OPS-101 |
| Roll back automatically when errors rise after a deploy | mitigate | platform team | 2026-02-13 | OPS-102 |
| Alert on fast error budget burn | detect | SRE | 2026-01-30 | OPS-103 |
| Show deploys on the service dashboard | detect | SRE | 2026-01-30 | OPS-104 |

## Lessons learned

Look at what changed before looking at what broke.

## Evidence

Fictional example: a real report links dashboards, logs and the change.
