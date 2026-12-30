# Post-mortem: checkout returned errors after a connection pool change

This is a fictional example written to show how the full template reads when filled in.

| Field | Value |
|---|---|
| Incident ID | INC-0001 |
| Date | 2026-01-14 |
| Severity | SEV2 |
| Priority during the incident | P2 |
| Status | Final |
| Author | Example author |
| Incident commander | Example commander |
| Services affected | checkout-api |

## Summary

A configuration change reduced the database connection pool of the checkout API from 50 to 5. As traffic rose, requests queued and timed out, and about one in five purchases failed for 34 minutes. Rolling the change back restored the service, and the incident was resolved 48 minutes after the first failures. No data was lost.

## Context

The checkout API receives every purchase of the online store and writes it to a relational database. It runs as several copies behind a load balancer, and changes reach production through an automated pipeline after one review.

Each copy keeps a small set of open database connections, called a connection pool. A request borrows a connection, uses it and gives it back. When all of them are busy, the next request waits, and after a few seconds it gives up with an error. With 50 connections per copy the service had ample room. With 5 it did not.

The change was meant to lower the cost of the test environment, where a pool of 5 is enough. Test and production read the same settings file.

| Item | Value |
|---|---|
| Service level objective | 99.9% of checkout requests succeed, over 30 days |
| Error budget | about 30,000 failed requests in a month of 30 million |
| Normal state before the incident | error rate below 0.05% |

## Impact

| Measure | Value |
|---|---|
| Customers or users affected | about 1,900 people who tried to buy |
| Failed requests or transactions | about 14,400 requests, 21% of checkout requests |
| Duration of customer impact | 34 minutes |
| SLO error budget consumed | 48% of the monthly budget |
| Money, contracts or data at risk | about US$ 29,700 in orders not completed (estimate), no data loss |

### Impact over time

| Window | Checkout requests | Failed | Error rate |
|---|---|---|---|
| 18:02 to 18:07 | 8,000 | 640 | 8% |
| 18:07 to 18:12 | 9,000 | 1,440 | 16% |
| 18:12 to 18:17 | 9,800 | 2,058 | 21% |
| 18:17 to 18:22 | 10,400 | 2,392 | 23% |
| 18:22 to 18:27 | 11,000 | 2,640 | 24% |
| 18:27 to 18:32 | 11,400 | 2,964 | 26% |
| 18:32 to 18:36 | 9,000 | 2,266 | 25% |
| **Total, 34 minutes** | **68,600** | **14,400** | **21%** |

The error rate kept rising with traffic. Had the change shipped during the daily peak, the same fault would have failed many more purchases.

### Customers and business

| Measure | Value | How it was obtained |
|---|---|---|
| People who saw at least one error | 1,900 | distinct sessions with a failed checkout |
| Completed the purchase later the same day | 1,240, 65% | orders matched by session |
| Did not come back that day | 660, 35% | the remainder |
| Orders possibly lost | about US$ 29,700 | 660 multiplied by an average order of US$ 45; an upper estimate |
| Support contacts | 86 | support queue |
| Payments charged without an order | 0 | reconciliation at 19:30 |

### What was and was not affected

| Part of the store | Effect |
|---|---|
| Checkout and payment | failing for about one in five requests |
| Order confirmation e-mail | delayed while the queue drained |
| Browsing, search and login | not affected |
| Orders placed before 18:02 | not affected |
| Customer and order data | nothing lost or exposed |

### Error budget and service level

| Measure | Value |
|---|---|
| Objective | 99.9% of checkout requests succeed, over 30 days |
| Requests expected in the month | about 30 million |
| Failures the objective allows | about 30,000 |
| Failures in this incident | about 14,400, 48% of the allowance |
| Best result still possible for the month | 99.95%, if nothing else fails |
| Consequence under the error budget policy | risky releases of the checkout wait while the remaining budget is watched |

### Why SEV2

One main function, buying, failed for part of the users with no workaround for those who hit it. It was not SEV1 because most purchases kept working and no data was lost or exposed.

## People involved

Roles are listed instead of names. The report is about how the system behaved.

| Role | Responsibility in this incident |
|---|---|
| On-call engineer (primary) | acknowledged the page, investigated and ran the rollback |
| Incident commander | declared the incident, coordinated and decided the rollback |
| Database engineer | confirmed that the database was healthy |
| Checkout developer | explained the change and checked the orders afterwards |
| Communications lead | updated the company and the status page |
| Support team | collected customer reports and answered them |

## Detection

The error rate alert fired 9 minutes after the first failures. The alert waits for 5 minutes of errors and its threshold was set for total outages, not for partial ones. No customer report arrived before the alert.

## Timeline

All times in UTC.

| Time | Who | What happened | Source |
|---|---|---|---|
| 16:40 | Checkout developer | change opened: pool size from 50 to 5, described as a test setting | pull request (E1) |
| 17:30 | Reviewer | change approved | pull request (E1) |
| 17:58 | Pipeline | change deployed to production | pipeline log (E2) |
| 18:02 | System | impact starts: requests wait for a connection and time out | load balancer metrics (E3, E4) |
| 18:11 | Monitoring | error rate alert fires and pages the primary on-call | monitoring (E5) |
| 18:13 | On-call engineer | acknowledges the page and opens the error dashboard | pager |
| 18:15 | Incident commander | declares a P2 incident and opens the incident channel | chat |
| 18:17 | On-call engineer | sees timeouts waiting for the database and suspects the database | logs (E3) |
| 18:19 | Communications lead | first internal update: purchases failing, cause unknown | chat (E7) |
| 18:21 | Database engineer | joins and starts checking the database | chat |
| 18:24 | Communications lead | status page: some purchases are failing | status page |
| 18:26 | Support team | first customer reports arrive | support queue |
| 18:28 | Database engineer | database is healthy: low CPU, few open connections | database metrics (E6) |
| 18:31 | On-call engineer | compares the start of the errors with the deploy history | pipeline log (E2) |
| 18:32 | Checkout developer | confirms that the change also applied to production | chat (E7) |
| 18:33 | Incident commander | decides to roll the change back | chat (E7) |
| 18:36 | On-call engineer | rollback finished, errors stop | pipeline log (E2) |
| 18:40 | Communications lead | status page: purchases are working, we are monitoring | status page |
| 18:50 | Incident commander | queue drained, error rate normal for 10 minutes, incident resolved | dashboard (E4) |
| 19:05 | Communications lead | final internal update and status page closed | status page |
| 19:30 | Checkout developer | orders reconciled: no order was charged without being recorded | database query (E8) |

| Metric | Value |
|---|---|
| Time to detect (impact starts to detected) | 9 minutes |
| Time to acknowledge (detected to acknowledged) | 2 minutes |
| Time to mitigate (impact starts to mitigated) | 34 minutes |
| Time to resolve (impact starts to resolved) | 48 minutes |

## Containment and recovery

| Time | Action | Why | Result |
|---|---|---|---|
| 18:17 | looked for slow or blocked queries | the errors mentioned the database | nothing found |
| 18:28 | ruled out the database | CPU and connections were low, which pointed to the client side | search moved to the application |
| 18:33 | chose rollback instead of raising the value by hand | returns to a configuration that was known to work | decision recorded in the channel |
| 18:36 | rolled the change back | one command, already used before | errors stopped |
| 18:40 | watched error rate and queue for 10 minutes | a rollback is not a resolution until it is confirmed | stable at 18:50 |
| 19:30 | reconciled orders | failed requests can leave payments half done | no inconsistency |

Restarting the service was considered and discarded: it would have loaded the same wrong value.

## Communication

| Time | Audience | Message |
|---|---|---|
| 18:19 | company | Some purchases are failing. We are investigating. Next update in 15 minutes. |
| 18:24 | customers | Some purchases are not completing. Our team is working on it. |
| 18:33 | company | Cause found in a configuration change. Rolling it back now. |
| 18:40 | customers | Purchases are working again. We are monitoring. |
| 19:05 | company | Resolved. Report to follow within five business days. |

## Root cause and contributing factors

The pool size meant for a small test environment was applied to production, because both environments read the same settings file and nothing between the change and the customer checked the effect.

### Five whys

1. Why did purchases fail? Requests timed out waiting for a database connection.
2. Why was there no connection? The pool had been reduced to 5.
3. Why did production get that value? Test and production read the same file.
4. Why did review not catch it? The change showed a number with no indication of the environment.
5. Why did the rollout not stop? The pipeline does not check error rate after a deploy.

### Contributing factors

- No load test runs on configuration changes.
- The first 20 minutes went into looking at the database, which was healthy.
- The error message named the database, so it was the natural first suspect.
- Recent deploys were not shown on the dashboard used during the incident.

## Response

The team first suspected the database. Comparing the incident start with the deploy history pointed to the change, and the rollback took 3 minutes. Declaring the incident early gave one place for updates and let the investigation continue without interruptions.

## What went well

- The page was acknowledged in 2 minutes.
- The rollback was one command and worked first time.
- Updates went out at a fixed rhythm, inside and outside the company.

## What went wrong

- The alert was slow for a partial failure.
- Recent deploys were not visible on the dashboard.
- Nothing warned that a test value was about to reach production.

## Where we got lucky

- The change shipped before the daily peak, not during it.

## Action items

| Action | Type | Owner | Due date | Ticket |
|---|---|---|---|---|
| Separate configuration files per environment | prevent | checkout team | 2026-01-23 | OPS-101 |
| Roll back automatically when errors rise after a deploy | mitigate | platform team | 2026-02-13 | OPS-102 |
| Alert on fast error budget burn | detect | SRE | 2026-01-30 | OPS-103 |
| Show deploys on the service dashboard | detect | SRE | 2026-01-30 | OPS-104 |
| Reject a pool size below 20 in production | prevent | checkout team | 2026-02-06 | OPS-105 |
| Add the pool usage to the database runbook | mitigate | SRE | 2026-01-23 | OPS-106 |

## Lessons learned

Look at what changed before looking at what broke.

## Evidence

The excerpts below are illustrative, written for this fictional example. In a real report each one is copied from the system named as its source, with secrets and personal data removed.

### E1. The change

Source: pull request, opened 16:40 and approved 17:30.

```
config/settings.yaml   (read by test and production)
 database:
-  pool_size: 50
+  pool_size: 5     # lower cost of the test environment
```

What it shows: the value applied to both environments, and nothing in the change says so.

### E2. Deploy and rollback

Source: pipeline log.

```
17:58:04Z deploy  checkout-api  version=142  environment=production  status=success
18:31:10Z history checkout-api  last change: version=142 at 17:58:04Z
18:36:02Z rollback checkout-api  version=141  environment=production  status=success
```

What it shows: the errors started four minutes after version 142 and stopped with the return to 141.

### E3. Application log

Source: log search for checkout-api, level error, from 18:00.

```
18:02:11Z ERROR checkout-api request=POST /checkout status=503
          message="timeout waiting for a database connection after 3000 ms"
18:02:11Z ERROR checkout-api request=POST /checkout status=503
          message="timeout waiting for a database connection after 3000 ms"
18:36:09Z INFO  checkout-api connections available, queue draining
```

What it shows: requests failed while waiting for a connection, not while running a query.

### E4. Load balancer metrics

Source: dashboard of the load balancer, five minute sums.

```
window_start  requests  http_5xx  error_rate
18:02            8000       640        8%
18:07            9000      1440       16%
18:12            9800      2058       21%
18:17           10400      2392       23%
18:22           11000      2640       24%
18:27           11400      2964       26%
18:32            9000      2266       25%   (window ends 18:36)
total           68600     14400       21%
```

What it shows: the size and the duration of the impact used in this report.

### E5. The alert

Source: monitoring, alert history.

```
alert=CheckoutErrorRate  condition="error rate > 15% for 5m"
pending  18:06:00Z
firing   18:11:00Z  page sent to the primary on-call
```

What it shows: the threshold was high and the wait was long, which explains the 9 minutes to detect.

### E6. Database metrics

Source: database dashboard, read at 18:28.

```
metric                     before 17:58    at 18:28
cpu                                 35%         12%
open connections (8 copies)         400          40
slow queries, last 30 min             0           0
```

What it shows: the database was idle, and the number of connections had dropped ten times.

### E7. Incident channel

Source: chat export of the incident channel.

```
18:19 communications-lead  Purchases are failing. Cause unknown. Next update in 15 minutes.
18:32 checkout-developer   The pool change was meant for test. It reads the same file as production.
18:33 incident-commander   Decision: roll back to the previous version now.
```

What it shows: when the cause was confirmed and when the decision was taken.

### E8. Reconciliation of orders

Source: database query run at 19:30.

```
period: 18:02 to 18:36
sessions with a failed checkout ............ 1900
  completed a purchase later that day ...... 1240
  did not return that day ..................  660
payments charged without a recorded order ..    0
```

What it shows: the customer numbers of the impact analysis, and that no payment was left half done.
