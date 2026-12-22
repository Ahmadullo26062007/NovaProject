#!/bin/sh
# Container entrypoint: caches config/routes from the runtime environment, then runs the role's command.
# Migrations are NOT run here — the deploy runs them once (docs/RELEASE.md §3).
set -e
php artisan config:cache
php artisan route:cache
php artisan event:cache
exec "$@"
