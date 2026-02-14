SHELL := /bin/bash

PYTHON ?= python3
PIP    ?= $(PYTHON) -m pip
PYTEST ?= $(PYTHON) -m pytest

.PHONY: help setup test lint format lint-fix format-fix pr-check

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-15s %s\n", $$1, $$2}'

setup: ## Install dev dependencies
	$(PIP) install -r requirements-dev.txt

test: ## Run tests (excludes integration)
	$(PYTEST) -m "not integration"

lint: ## Lint with ruff
	$(PYTHON) -m ruff check .

format: ## Check formatting with ruff (no changes)
	$(PYTHON) -m ruff format --check .

lint-fix: ## Auto-fix lint issues
	$(PYTHON) -m ruff check --fix .

format-fix: ## Auto-format code with ruff
	$(PYTHON) -m ruff format .

pr-check: ## Verify ARCHITECTURE.md is updated before PR
	bash scripts/check-architecture.sh main
