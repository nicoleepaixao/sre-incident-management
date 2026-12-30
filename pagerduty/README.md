# PagerDuty as code

Team, on-call schedules, escalation policies, services and Alertmanager integrations, managed with Terraform.

**Status:** the configuration passes `terraform validate`. It was not applied to a PagerDuty account.

## What it creates

| Resource | Detail |
|---|---|
| Team and users | three users: `oncall-primary`, `oncall-secondary`, `oncall-manager` |
| Schedules | primary and secondary rotate weekly and never hold the same person, plus a manager schedule |
| Escalation | P1-P2, P3 and P4-P5 policies, described in the [handbook](../on-call/handbook.md) |
| Services | `production-critical`, `production-warning`, `production-info` |
| Integrations | one Prometheus/Alertmanager key per service |
| Maintenance window | optional |

## Use

Requirements: Terraform 1.5 or newer and a PagerDuty API token with admin access.

```bash
cd terraform
export TF_VAR_pagerduty_token   # set it in your shell, never in a file
terraform init
terraform plan
terraform apply
```

To use real people, set `users` in a `terraform.tfvars` file. Keep the three names, because the schedules refer to them, and change the e-mails:

```hcl
users = [
  { name = "oncall-primary", email = "primary@example.com", role = "user" },
  { name = "oncall-secondary", email = "secondary@example.com", role = "user" },
  { name = "oncall-manager", email = "manager@example.com", role = "user" },
]
```

Read the integration keys after applying. They are secrets:

```bash
terraform output -raw critical_integration_key
```

## Not included

- **Incident Workflows.** PagerDuty retired Response Plays, so none is created. Add an Incident Workflow if your plan offers it.
- **Slack.** Connect it in PagerDuty; this code does not configure it.
