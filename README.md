# SRE incident management

On-call with PagerDuty as code, runbooks for common alerts and blameless post-mortems.

**Status:** tests and `terraform validate` run in CI on every push. The Terraform was not applied to a PagerDuty account, and the runbook commands were not executed against a cluster.

![Incident lifecycle](docs/architecture-overview.png)

**[Architecture diagrams (PDF)](docs/architecture-diagrams.pdf):** lifecycle, escalation, rotation and checks in CI.

**[Implementation guide (PDF)](docs/implementation-guide.pdf):** incident fundamentals, worked scenarios, handbook, PagerDuty code, runbooks, post-mortems and what was tested.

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
