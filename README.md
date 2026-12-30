<div align="center">

# SRE Incident Management

**On-call with PagerDuty as code, runbooks for common alerts and blameless post-mortems.**

![License](https://img.shields.io/badge/license-MIT-green) ![Terraform](https://img.shields.io/badge/terraform-PagerDuty-7B42BC) ![Python](https://img.shields.io/badge/python-3.12-blue)

**[Implementation guide (PDF)](docs/implementation-guide.pdf)**

</div>

---

## Overview

Everything a team needs around an incident, from the page to the lesson learned: who is called, what to do when the alert fires and how to write down what happened.

---

## Architecture

![Incident lifecycle](docs/arquitetura.svg)

- **Alerting and on-call:** PagerDuty services, schedules and escalation policies in Terraform.
- **Response:** one runbook per common alert and an on-call handbook.
- **Learning:** post-mortem templates and a checker that rejects incomplete reports.
- **Coverage (design only):** how to find gaps between vacations and on-call schedules.

---

## Key Information

| Area | Folder | Status |
|---|---|---|
| PagerDuty as code | [pagerduty](pagerduty/README.md) | Terraform validates, not applied to a PagerDuty account |
| Runbooks | [runbooks](runbooks/high-cpu.md) | 5 alerts |
| On-call handbook | [on-call](on-call/handbook.md) | ready to adapt |
| Coverage panel | [on-call/coverage-design](on-call/coverage-design/README.md) | design only |
| Post-mortems | [postmortem](postmortem/writing-guide.md) | 4 templates, 1 fictional example, checker |

---

## Tech Stack

| Tool | Use | Why |
|---|---|---|
| Terraform | PagerDuty configuration | schedules and escalations reviewed like code |
| PagerDuty | paging | escalation when nobody answers |
| Python | post-mortem checker | no dependencies to install |
| GitHub Actions | CI | tests, link check and Terraform validation |

---

## Getting Started

1. Configure PagerDuty: follow [pagerduty](pagerduty/README.md) and review the plan before applying.
2. Adapt the [on-call handbook](on-call/handbook.md) and the runbooks to your services.
3. After an incident, copy a template from [postmortem/templates](postmortem/templates/incident-full.md).
4. Check the report: `python3 postmortem/scripts/check_postmortem.py your-report.md`

---

## Running Tests

```bash
pip install pytest
pytest -q
terraform -chdir=pagerduty/terraform init -backend=false
terraform -chdir=pagerduty/terraform validate
```

---

## Project Structure

```text
pagerduty/     Terraform for services, schedules and escalations
runbooks/      what to do when an alert fires
on-call/       handbook and coverage panel design
postmortem/    templates, example, checker and writing guide
docs/          diagram and PDF guide
tests/         link check
```

---

## Features

- Escalation policies by priority.
- Runbooks linked to alerts.
- Timeline with time to detect, mitigate and resolve.
- Action items that require an owner and a date.

---

## Connect

[![GitHub](https://img.shields.io/badge/GitHub-nicoleepaixao-181717?style=for-the-badge&logo=github)](https://github.com/nicoleepaixao)

---

## Disclaimer

Names, addresses and the incident example are fictional. The idea of collecting post-mortem templates follows [dastergon/postmortem-templates](https://github.com/dastergon/postmortem-templates) (CC0).

_Last updated: December 2026_
