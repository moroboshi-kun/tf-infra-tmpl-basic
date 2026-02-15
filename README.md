# Terraform Multi-Environment Template

This repository provides a structured, production-ready Terraform
template for managing multiple environments using isolated root modules
and remote state stored in AWS (S3 + DynamoDB).

The design emphasizes:

-   Environment isolation
-   Remote state safety
-   Predictable workflows
-   CI/CD friendliness
-   Production safeguards

------------------------------------------------------------------------

## Repository Structure

    .
    ├── envs
    │   ├── dev
    │   │   ├── backend.hcl
    │   │   ├── backend.tf
    │   │   ├── main.tf
    │   │   ├── outputs.tf
    │   │   ├── providers.tf
    │   │   ├── terraform.tfvars
    │   │   ├── variables.tf
    │   │   └── versions.tf
    │   ├── staging
    │   └── prod
    ├── modules
    ├── Makefile
    ├── .pre-commit-config.yaml
    ├── LICENSE
    └── README.md

------------------------------------------------------------------------

## Design Philosophy

### 1. Directory per Environment

Each environment (`dev`, `staging`, `prod`) is a fully independent
Terraform root module.

This ensures:

-   Separate state files
-   Independent lifecycle
-   No workspace misuse
-   Safer production operations

Each environment must be initialized and applied independently.

------------------------------------------------------------------------

### 2. Remote Backend Configuration

Each environment contains:

**backend.tf**

``` hcl
terraform {
  backend "s3" {}
}
```

**backend.hcl**

``` hcl
bucket         = "my-tf-state-bucket"
key            = "envs/dev/terraform.tfstate"
region         = "us-east-1"
dynamodb_table = "terraform-locks"
encrypt        = true
```

Initialize the backend with:

``` bash
terraform init -backend-config=backend.hcl
```

### Bootstrapping the Remote Backend

Before using this template, you must provision the S3 bucket and
DynamoDB table used for remote state.

You can use the following template repository to bootstrap the AWS
backend infrastructure:

https://github.com/moroboshi-kun/terraform-aws-backend

That repository provisions:

-   An S3 bucket for Terraform state storage
-   A DynamoDB table for state locking
-   Required encryption and best-practice settings

It is recommended to deploy that backend infrastructure first, then
configure each environment in this repository to reference the created
backend.

------------------------------------------------------------------------

### 3. Provider & Version Management

Each environment defines:

**versions.tf** - Terraform version constraints - Provider version
constraints

**providers.tf** - Provider configuration (e.g., AWS region)

This ensures:

-   Reproducible builds
-   Controlled upgrades
-   Predictable behavior across environments

------------------------------------------------------------------------

## Prerequisites

-   Terraform \>= 1.5.0 (or as defined in `versions.tf`)
-   AWS credentials configured
-   Remote backend infrastructure already created (S3 + DynamoDB)

### Optional: pre-commit Integration

This repository includes configuration for the Python-based
**pre-commit** framework.

Website: https://pre-commit.com/

`pre-commit` allows you to automatically run checks before commits are
created, improving code quality and consistency.

This repository uses:

-   `terraform_fmt`
-   `terraform_validate`
-   `terraform_checkov`

Configuration file: `.pre-commit-config.yaml`

To install:

``` bash
pip install pre-commit
pre-commit install
```

After installation, hooks will automatically run during `git commit`.

------------------------------------------------------------------------

## Makefile Usage

This repository includes a production-safe Makefile to standardize
operations.

### Default Environment

If no environment is specified, `dev` is used:

``` bash
make plan
```

------------------------------------------------------------------------

## Available Commands

### Initialize

``` bash
make init ENV=dev
```

Initializes Terraform and configures the backend.

------------------------------------------------------------------------

### Plan

``` bash
make plan ENV=staging
```

Creates a saved execution plan (`tfplan`) inside the selected
environment directory.

This enforces a plan → apply workflow.

------------------------------------------------------------------------

### Apply

``` bash
make apply ENV=prod
```

Behavior:

-   Applies the previously generated `tfplan`
-   Requires confirmation when targeting `prod`
-   Prevents accidental production deployment

------------------------------------------------------------------------

### Destroy

``` bash
make destroy ENV=dev
```

Destroys infrastructure in the selected environment.

Production requires confirmation.

------------------------------------------------------------------------

### Validate

``` bash
make validate ENV=dev
```

Validates Terraform configuration.

------------------------------------------------------------------------

### Format

``` bash
make fmt
```

Formats all Terraform code recursively.

------------------------------------------------------------------------

### Clean

``` bash
make clean
```

Removes local Terraform artifacts:

-   `.terraform/`
-   `tfplan` files

------------------------------------------------------------------------

## Safe Production Workflow

Recommended flow for production:

``` bash
make init ENV=prod
make plan ENV=prod
make apply ENV=prod
```

Production apply requires manual confirmation and applies only the
previously generated plan file.

This guarantees:

-   No unexpected changes
-   Reviewed plan is what gets executed
-   Reduced operational risk

------------------------------------------------------------------------

## Modules Directory

Reusable infrastructure components should be placed in:

    modules/

Environment root modules should remain thin and call reusable modules
rather than defining complex infrastructure directly.

Example:

``` hcl
module "vpc" {
  source = "../../modules/vpc"
  environment = var.environment
}
```

------------------------------------------------------------------------

## CI/CD Integration

The Makefile is CI-friendly.

Example CI usage:

``` bash
make init ENV=dev
make plan ENV=dev
```

Because environments are directory-isolated, pipelines can safely target
specific environments without risk of cross-state contamination.

------------------------------------------------------------------------

## Recommended Workflow

1.  Develop and test in `dev`
2.  Promote changes to `staging`
3.  Apply to `prod` only after validation
4.  Always use the plan → apply workflow

------------------------------------------------------------------------

## Notes

-   Do not use Terraform workspaces for environment separation in this
    structure.
-   Do not manually edit state files.
-   Avoid hardcoding secrets in `backend.hcl`.
-   Commit `.terraform.lock.hcl` for provider version reproducibility.

------------------------------------------------------------------------

## License

This project is licensed under the MIT License.

See the `LICENSE` file for full details.

------------------------------------------------------------------------

This template is designed to be:

-   Simple
-   Safe
-   Predictable
-   Scalable
-   Easy to extend into CI/CD pipelines
