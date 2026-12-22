#!/usr/bin/env bash
# Builds the Flutter web app for infra/deploy (served by nginx next to the API, same domain).
#   scripts/build-web.sh                 -> infra/deploy/web
#   OUT=/srv/nova-web SENTRY_DSN=... NOVA_ENV=production scripts/build-web.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${OUT:-$ROOT/infra/deploy/web}"
NOVA_ENV="${NOVA_ENV:-beta}"

cd "$ROOT/mobile"
defines=(--dart-define="NOVA_ENV=$NOVA_ENV")
# The API URL is not baked in: a release web build calls /api/v1 on the domain it is served from.
[[ -n "${SENTRY_DSN:-}" ]] && defines+=(--dart-define="SENTRY_DSN=$SENTRY_DSN")

# --csp: no eval in the generated JS; --no-web-resources-cdn: CanvasKit is served by us, not gstatic.
flutter build web --release --csp --no-web-resources-cdn --no-source-maps "${defines[@]}"

mkdir -p "$OUT"
# Replace the previous build in place (nginx mounts the folder read-only) — but only a folder that
# is empty or holds a previous build, never whatever OUT happens to point at.
if [[ -n "$(ls -A "$OUT")" && ! -f "$OUT/flutter_bootstrap.js" ]]; then
  echo "Refusing to clear $OUT: it is not empty and holds no previous web build." >&2
  exit 1
fi
find "$OUT" -mindepth 1 -delete
cp -R build/web/. "$OUT/"
echo "Web app -> $OUT ($(du -sh "$OUT" | cut -f1))"
