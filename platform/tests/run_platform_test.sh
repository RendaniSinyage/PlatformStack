#!/usr/bin/env bash
# Platform test: platformstack's built images together (custom Postgres, Pulsar hub, Pulsar tenant with the Sticks
# engine), then checks run inside the tenant. Each app is tested in its own repo; this is the layer above.
#   PULSAR_DB_IMAGE / PULSAR_HUB_IMAGE / PULSAR_TENANT_IMAGE   the images to test (default the :local builds)
# The repo is public: on failure only container state is printed, never container logs.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
PLATFORM="$(cd "$HERE/.." && pwd)"
WORK="$(mktemp -d)"
rand() { python3 -c 'import secrets; print(secrets.token_urlsafe(24))'; }
umask 022
rand >"$WORK/engine_secret"
export PLATFORM_TEST_SECRET_FILE="$WORK/engine_secret"
export PULSAR_DB_ROOT_PASSWORD="$(rand)" PULSAR_HUB_ADMIN_PASSWORD="$(rand)" PULSAR_TENANT_ADMIN_PASSWORD="$(rand)"
compose() { docker compose -p platform-test -f "$PLATFORM/docker-compose.pulsar.yml" -f "$HERE/docker-compose.platform-test.yml" "$@"; }
cleanup() {
  compose down -v --remove-orphans >/dev/null 2>&1 || true
  rm -rf "$WORK"
}
trap cleanup EXIT

docker network create rokct_tenants >/dev/null 2>&1 || true
compose up -d --quiet-pull postgres hub tenant >/dev/null
for _ in $(seq 1 60); do
  [ "$(docker inspect -f '{{.State.Health.Status}}' "$(compose ps -q tenant)")" = healthy ] && break
  sleep 5
done
if [ "$(docker inspect -f '{{.State.Health.Status}}' "$(compose ps -q tenant)")" != healthy ]; then
  echo "FAIL tenant did not become healthy"
  compose ps --format '{{.Service}} {{.State}} {{.Status}}'
  exit 1
fi
echo "PASS stack is up (postgres, hub, tenant)"
compose exec -T tenant python - <"$HERE/check_credits.py"
