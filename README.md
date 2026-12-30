# SRE incident management

On-call with PagerDuty as code, runbooks for common alerts and blameless post-mortems.

**Status:** tests and `terraform validate` run in CI on every push. The cluster commands in the runbooks were tested on a local kind cluster with simulated failures; the AWS commands and the certificate DNS and HTTP challenges were not. The Terraform was not applied to a PagerDuty account.

![Incident lifecycle](docs/architecture-overview.png)

**[Architecture diagrams (PDF)](docs/architecture-diagrams.pdf):** lifecycle, escalation, rotation and checks in CI.

**[Implementation guide (PDF)](docs/implementation-guide.pdf):** incident fundamentals, reliability metrics (SLI, SLO, MTTA, MTTR), on-call, classification, tools, worked scenarios, handbook, PagerDuty code, runbooks, post-mortems and what was tested.

**[Example post-mortem (PDF)](docs/postmortem-example.pdf):** a fictional incident, written as a finished report.

## How it works

| Phase | Route |
|---|---|
| Page | alert, PagerDuty service, escalation policy, on-call engineer |
| Respond | priority, runbook, mitigation, resolution checks |
| Learn | post-mortem template, checker, review, action items |

## Escalation

| Priority | Primary | Next | Then | Repeats |
|---|---|---|---|---|
| P1, P2 | at once | secondary at 5 min | manager at 20 min | 3 times |
| P3 | at once | manager at 30 min | | 2 times |
| P4, P5 | low urgency, office hours | | | none |

## Classification

| Priority | Example | Response |
|---|---|---|
| P1 | site down, data exposed | page at once |
| P2 | payments failing for part of the users | page at once |
| P3 | slowness with a workaround | page, resolve in the shift |
| P4 | certificate expiring in 30 days | next business day |
| P5 | log noise | backlog |

## Post-mortem templates

| Template | Use for |
|---|---|
| [Full](postmortem/templates/incident-full.md) | SEV1 and SEV2 |
| [Lightweight](postmortem/templates/incident-lightweight.md) | SEV3 and SEV4 |
| [Security](postmortem/templates/security-incident.md) | data exposure or unauthorised access |
| [Customer report](postmortem/templates/customer-report.md) | the version sent to a customer |

A [filled example](postmortem/examples/2026-01-14-checkout-errors.md) and a [writing guide](postmortem/writing-guide.md) come with them.

## What is in the repository

| Folder | Content |
|---|---|
| [pagerduty](pagerduty/README.md) | Terraform for team, schedules, escalation and services |
| [on-call](on-call/handbook.md) | handbook and the design of a coverage panel |
| [runbooks](runbooks/high-error-rate.md) | five alerts |
| [postmortem](postmortem/writing-guide.md) | four templates, one fictional example and a checker |

## Usage

```bash
cd pagerduty/terraform
export TF_VAR_pagerduty_token   # set it in your shell, never in a file
terraform init && terraform plan
```

After an incident, copy a template and check it:

```bash
python3 postmortem/scripts/check_postmortem.py your-report.md
```

## Testing

```bash
pip install pytest && pytest -q
terraform -chdir=pagerduty/terraform init -backend=false
terraform -chdir=pagerduty/terraform validate
```

## What testing revealed

- The secondary rotation put the same person as primary and secondary one day a week.
- Critical incidents resolved themselves after 30 minutes, even with the problem still there.
- The handbook promised escalation times that the Terraform did not have.
- One runbook deleted the TLS secret to force a renewal.

All are fixed, and the first three are now tests.

## Cost

No cloud resource is created. PagerDuty is billed by its own plan.

## Limitations

- No page was ever sent; Slack and Incident Workflows are not configured.
- The coverage panel is a design only.
- Names, addresses and the incident example are fictional.

## License

[MIT](LICENSE). The idea of collecting post-mortem templates follows [dastergon/postmortem-templates](https://github.com/dastergon/postmortem-templates) (CC0).
