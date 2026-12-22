# NOVA — common developer commands. Run `make help`.
.DEFAULT_GOAL := help
SHELL := /bin/bash

BACKEND := backend
MOBILE  := mobile

help: ## Show available commands
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN{FS=":.*?## "}{printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2}'

# --- Infrastructure -------------------------------------------------------
up: ## Start Postgres (5433) and Redis (6380)
	docker compose up -d --wait

down: ## Stop infrastructure (data is kept)
	docker compose down

ps: ## Show infrastructure status
	docker compose ps

db-shell: ## Open psql in the dev database
	docker exec -it nova-postgres psql -U nova -d nova

ci-status: ## Show GitHub Actions status for HEAD (or SHA=…), no gh needed
	@./scripts/ci-status.sh

# --- Backend --------------------------------------------------------------
backend-setup: ## Install deps, create .env, migrate and seed
	cd $(BACKEND) && composer install
	cd $(BACKEND) && [ -f .env ] || cp .env.example .env
	cd $(BACKEND) && php artisan key:generate --no-interaction --force
	cd $(BACKEND) && php artisan migrate --seed --no-interaction

backend-serve: ## Run API on http://localhost:8000
	cd $(BACKEND) && php artisan serve --port=8000

backend-queue: ## Run queue worker
	cd $(BACKEND) && php artisan queue:work --tries=3

backend-test: ## Run backend test suite (PostgreSQL nova_test)
	cd $(BACKEND) && php artisan test

backend-lint: ## Check code style (Pint)
	cd $(BACKEND) && ./vendor/bin/pint --test

backend-stan: ## Static analysis (Larastan level 6)
	cd $(BACKEND) && ./vendor/bin/phpstan analyse --memory-limit=1G

backend-fix: ## Fix code style (Pint)
	cd $(BACKEND) && ./vendor/bin/pint

# --- Mobile ---------------------------------------------------------------
mobile-setup: ## Fetch Flutter packages
	cd $(MOBILE) && flutter pub get

mobile-run: ## Run app on connected device/emulator
	cd $(MOBILE) && flutter run

mobile-test: ## Run Flutter tests
	cd $(MOBILE) && flutter test

mobile-analyze: ## Static analysis
	cd $(MOBILE) && flutter analyze

web-build: ## Build the Flutter web app into infra/deploy/web (OUT=… to change)
	scripts/build-web.sh

# --- All ------------------------------------------------------------------
test: backend-test mobile-test ## Run all tests
check: backend-lint backend-stan mobile-analyze test ## Lint + analyze + test

.PHONY: help up down ps db-shell backend-setup backend-serve backend-queue backend-test backend-lint backend-stan backend-fix mobile-setup mobile-run mobile-test mobile-analyze web-build test check
