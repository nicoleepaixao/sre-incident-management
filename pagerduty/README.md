# PagerDuty as code

## Overview

This project demonstrates how to manage PagerDuty incident management infrastructure entirely as code using Terraform. It includes team setup, on-call schedules with weekly rotations, tiered escalation policies (P1 through P5), service definitions with Prometheus/Alertmanager integrations, maintenance windows, and automated response plays for critical incidents.

The `/docs` folder contains a complete on-call handbook and operational runbooks for common production incidents.

---

## Key Information

| | |
|---|---|
| **Type** | Study / Reference Implementation |
| **Category** | Process Management — Incident Response |
| **Provider** | PagerDuty |
| **IaC Tool** | Terraform |
| **Status** | Complete |

---

## Tech Stack

| Technology | Purpose |
|---|---|
| Terraform | Infrastructure as Code |
| PagerDuty Provider | PagerDuty resource management |
| HCL | Configuration language |

---

## Getting Started

### Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/downloads) >= 1.5.0
- A PagerDuty account with an API token (Admin access)

### Steps

1. Clone the repository:

```bash
git clone https://github.com/nicoleepaixao/pagerduty-terraform.git
cd pagerduty-terraform/terraform
```

2. Create a `terraform.tfvars` file:

```hcl
pagerduty_token = "your-pagerduty-api-token"

team_name = "Platform Engineering"

users = [
  {
    name  = "Alice Silva"
    email = "alice@company.com"
    role  = "user"
  },
  {
    name  = "Bob Santos"
    email = "bob@company.com"
    role  = "user"
  },
  {
    name  = "Carol Manager"
    email = "carol@company.com"
    role  = "user"
  }
]

timezone      = "America/Sao_Paulo"
slack_channel = "#incident-response"
```

3. Initialize and apply:

```bash
terraform init
terraform plan
terraform apply
```

4. Get the integration keys for Alertmanager:

```bash
terraform output -json critical_integration_key
terraform output -json warning_integration_key
terraform output -json info_integration_key
```

---

## Features

- Team and user management with role-based membership
- Three on-call schedules: primary (weekly), secondary (offset by 1 day), manager (static)
- Tiered escalation policies: P1-P2 (5/15/30 min), P3 (30 min/2h), P4-P5 (next business day)
- Three services with different urgency levels and timeout configurations
- Prometheus/Alertmanager integration for each service
- Maintenance window resource for planned downtime
- P1 response play with auto-responder mobilization
- Complete on-call handbook with priority definitions and handoff procedures
- Five operational runbooks for common Kubernetes incidents

---

