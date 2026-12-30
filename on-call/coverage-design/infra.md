# infra

All AWS infrastructure for `sre-vacation-panel`, as Terraform.

## Why Terraform, and why this came after the direct-AWS phase

The frontend, API and database were first stood up directly (documented step-by-step, not scripted) to validate the end-to-end flow and the data model against real usage before investing in automation around it. Once the shape of the infrastructure was proven, every one of those resources was re-expressed here as Terraform — this module doesn't describe new infrastructure, it describes the *same* infrastructure, now declarative and reproducible.

## Structure

```
infra/
├── README.md
└── terraform/
    ├── main.tf                # Cognito (if auth needed), API Gateway, Lambda wiring
    ├── modules/
    │   ├── vpc/                # public/private subnets for RDS + Lambda ENIs
    │   ├── rds/                # PostgreSQL instance, backup/HA config
    │   └── ecs/                # reserved for later container workloads, if any
    └── environments/
        ├── dev.tfvars
        ├── staging.tfvars
        └── prod.tfvars
```

## Environment separation

Terraform **Workspaces** back dev/staging/prod, with environment-specific variables in `environments/*.tfvars`. Each environment gets its own RDS instance and Lambda aliases — nothing is shared across environments except the Terraform module code itself.

## Why Workspaces and not separate root modules per environment

Workspaces keep the module definitions in one place, so a change to (for example) the RDS module's backup configuration is written once and promoted through environments via the pipeline (`pipelines/`), rather than needing the same edit copy-pasted across three separate root module directories. The trade-off: workspace state files share a backend configuration, so backend misconfiguration risk is concentrated in one place — mitigated by the pipeline never allowing a manual `terraform apply` outside of the reviewed workflow.

## Infrastructure pipeline

`pipelines/.github/workflows/` runs `terraform fmt -check`, `validate`, and `plan` on every pull request touching `infra/terraform/`, posting the plan output as a PR comment for review. `apply` runs only on merge to `main`, against the environment matching the target branch/tag.

## Status

🚧 Module skeleton defined. Not yet applied against a live AWS account.
