# ===========================================
# Terraform Multi-Environment Makefile
# ===========================================

# -------- Configuration --------

# Default environment (override with ENV=prod etc.)
ENV ?= dev

# Environment directory
ENV_DIR := envs/$(ENV)

# Backend config filename (must exist inside each env directory)
BACKEND_CONFIG := backend.hcl

# Terraform binary
TF := terraform

# Plan file name
PLAN_FILE := tfplan

# -------- Internal Safety Checks --------

.PHONY: check-env
check-env:
	@if [ ! -d "$(ENV_DIR)" ]; then \
		echo "Error: Environment '$(ENV)' does not exist."; \
		exit 1; \
	fi

.PHONY: confirm-prod
confirm-prod:
	@if [ "$(ENV)" = "prod" ]; then \
		echo ""; \
		echo "⚠️  WARNING: You are about to APPLY changes to PRODUCTION."; \
		echo ""; \
		read -p "Type 'yes' to continue: " confirm; \
		if [ "$$confirm" != "yes" ]; then \
			echo "Aborted."; \
			exit 1; \
		fi \
	fi

# -------- Core Terraform Commands --------

.PHONY: init
init: check-env
	@echo "Initializing Terraform for $(ENV)..."
	cd $(ENV_DIR) && $(TF) init -backend-config=$(BACKEND_CONFIG)

.PHONY: plan
plan: check-env
	@echo "Planning Terraform changes for $(ENV)..."
	cd $(ENV_DIR) && $(TF) plan -out=$(PLAN_FILE)

.PHONY: apply
apply: check-env confirm-prod
	@echo "Applying Terraform plan for $(ENV)..."
	cd $(ENV_DIR) && $(TF) apply $(PLAN_FILE)

.PHONY: destroy
destroy: check-env confirm-prod
	@echo "Destroying Terraform resources for $(ENV)..."
	cd $(ENV_DIR) && $(TF) destroy

# -------- Quality & Validation --------

.PHONY: validate
validate: check-env
	@echo "Validating Terraform configuration for $(ENV)..."
	cd $(ENV_DIR) && $(TF) validate

.PHONY: fmt
fmt:
	@echo "Formatting Terraform code..."
	$(TF) fmt -recursive

# -------- Maintenance --------

.PHONY: clean
clean:
	@echo "Removing local Terraform artifacts..."
	find . -type d -name ".terraform" -exec rm -rf {} +
	find . -type f -name "$(PLAN_FILE)" -exec rm -f {} +

# -------- Help --------

.PHONY: help
help:
	@echo ""
	@echo "Terraform Multi-Environment Makefile"
	@echo ""
	@echo "Usage:"
	@echo "  make <target> ENV=<environment>"
	@echo ""
	@echo "Targets:"
	@echo "  init        Initialize backend"
	@echo "  plan        Create execution plan (outputs tfplan)"
	@echo "  apply       Apply previously generated tfplan"
	@echo "  destroy     Destroy infrastructure"
	@echo "  validate    Validate configuration"
	@echo "  fmt         Format Terraform code"
	@echo "  clean       Remove local Terraform artifacts"
	@echo ""
	@echo "Examples:"
	@echo "  make init ENV=dev"
	@echo "  make plan ENV=staging"
	@echo "  make apply ENV=prod"
	@echo ""

