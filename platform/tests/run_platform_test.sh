#!/usr/bin/env bash
# Platform test: each app is tested in its own repo against stand-ins; here the same tests run with the stand-ins
# dropped, against platformstack's built images (custom Postgres, Pulsar hub, Pulsar tenant).
#   run_platform_test.sh <sticks-server checkout>
#   PULSAR_DB_IMAGE / PULSAR_HUB_IMAGE / PULSAR_TENANT_IMAGE   the images to test (default the :local builds)
# Rakazo (the Sticks engine inside the tenant image) is started too and must answer /health on its port.
# Now: sticks-server's e2e steps (e2e-steps.test.ts) with STICKS_E2E_PULSAR_SOCKET pointed at the tenant's real
# engine socket. The repo is public: on failure only container state is printed, never container logs.
set -euo pipefail
STICKS_SERVER="$(cd "${1:?usage: run_platform_test.sh <sticks-server checkout>}" && pwd)"
HERE="$(cd "$(dirname "$0")" && pwd)"
PLATFORM="$(cd "$HERE/.." && pwd)"
WORK="$(mktemp -d)"
rand() { python3 -c 'import secrets; print(secrets.token_urlsafe(24))'; }
umask 022
rand >"$WORK/engine_secret"
mkdir -p "$WORK/run" && chmod 0777 "$WORK/run"
export PLATFORM_TEST_SECRET_FILE="$WORK/engine_secret" PLATFORM_TEST_RUN_DIR="$WORK/run"
PLATFORM_TEST_HUB_TOKEN="$(rand)"
export PLATFORM_TEST_HUB_TOKEN
export PULSAR_DB_ROOT_PASSWORD="$(rand)" PULSAR_HUB_ADMIN_PASSWORD="$(rand)" PULSAR_TENANT_ADMIN_PASSWORD="$(rand)"
printf '%s' "$PULSAR_DB_ROOT_PASSWORD" >"$WORK/db_password"
python3 -c 'import base64, os; print(base64.b64encode(os.urandom(32)).decode(), end="")' >"$WORK/content_key"
PLATFORM_TEST_AUTH_SECRET="$(rand)"
PLATFORM_TEST_SUPERVISOR_TOKEN="$(rand)"
PLATFORM_TEST_SCREEN_SECRET="$(rand)" PLATFORM_TEST_UPDATER_TOKEN="$(rand)" PLATFORM_TEST_MEETING_KEY="$(rand)"
export PLATFORM_TEST_SUPERVISOR_TOKEN PLATFORM_TEST_SCREEN_SECRET PLATFORM_TEST_UPDATER_TOKEN PLATFORM_TEST_MEETING_KEY
export PLATFORM_TEST_DB_PASSWORD_FILE="$WORK/db_password" PLATFORM_TEST_CONTENT_KEY_FILE="$WORK/content_key" PLATFORM_TEST_AUTH_SECRET
compose() { docker compose -p platform-test -f "$PLATFORM/docker-compose.pulsar.yml" -f "$HERE/docker-compose.platform-test.yml" "$@"; }
cleanup() {
  compose down -v --remove-orphans >/dev/null 2>&1 || true
  rm -rf "$WORK" 2>/dev/null || sudo rm -rf "$WORK" 2>/dev/null || true
}
trap cleanup EXIT

# Rakazo's database, made before the tenant starts so the engine finds it on its first boot.
compose up -d postgres >/dev/null
for _ in $(seq 1 60); do
  [ "$(docker inspect -f '{{.State.Health.Status}}' "$(compose ps -q postgres)")" = healthy ] && break
  sleep 2
done
compose exec -T postgres psql -q -U postgres -c 'CREATE DATABASE sticks' >/dev/null
compose up -d hub tenant >/dev/null
health() { docker inspect -f '{{.State.Health.Status}}' "$(compose ps -q "$1")"; }
for _ in $(seq 1 60); do
  [ "$(health tenant)" = healthy ] && [ "$(health hub)" = healthy ] && [ -S "$WORK/run/pulsar.sock" ] && break
  sleep 5
done
if [ "$(health tenant)" != healthy ] || [ "$(health hub)" != healthy ] || [ ! -S "$WORK/run/pulsar.sock" ]; then
  echo "FAIL hub or tenant not healthy, or engine socket not served"
  compose ps --format '{{.Service}} {{.State}} {{.Status}}'
  exit 1
fi
# The socket is 0660 for the pulsar user in the container; the runner's tests are another user.
compose exec -T -u root tenant chmod 0666 /srv/pulsar/run/pulsar.sock
echo "PASS stack is up (platform postgres, hub, tenant with the engine socket)"

# Rakazo inside the tenant image: migrations ran against the platform Postgres and the engine answers /health.
rakazo=""
for _ in $(seq 1 36); do
  if compose exec -T tenant python -c 'import sys, urllib.request; sys.exit(0 if urllib.request.urlopen("http://127.0.0.1:3100/health", timeout=5).status == 200 else 1)' >/dev/null 2>&1; then
    rakazo=1
    break
  fi
  sleep 5
done
[ -n "$rakazo" ] || {
  echo "FAIL Rakazo (Sticks engine) in the tenant image did not answer /health"
  # The engine log's last lines, cut short (every value in this stack is a random test value).
  compose exec -T tenant sh -c 'f="${IGNITION_ROOT:-/srv/pulsar}/logs/sticks-engine.log"; echo "engine log: $(wc -l <"$f" 2>/dev/null || echo missing) lines"; awk "/^    at /{if(!seen){print prev2; print prev; seen=1}} {prev2=prev; prev=\$0}" "$f" 2>/dev/null | cut -c1-400; grep -m5 -E "(Error|ERROR|error)" "$f" 2>/dev/null | cut -c1-400' || true
  exit 1
}

# The hub's own engine (onboarding Sticks, Ray 2026-12-04), set up with no STICKS_* in its environment: the
# entrypoint's sticks_auto works everything out. It must answer /health like the tenant's.
hub_engine=""
for _ in $(seq 1 36); do
  if compose exec -T hub python -c 'import sys, urllib.request; sys.exit(0 if urllib.request.urlopen("http://127.0.0.1:3100/health", timeout=5).status == 200 else 1)' >/dev/null 2>&1; then
    hub_engine=1
    break
  fi
  sleep 5
done
[ -n "$hub_engine" ] || {
  echo "FAIL the hub's Sticks engine did not answer /health"
  compose exec -T hub sh -c 'f="${IGNITION_ROOT:-/srv/pulsar}/logs/sticks-engine.log"; echo "engine log: $(wc -l <"$f" 2>/dev/null || echo missing) lines"; grep -m5 -E "(Error|ERROR|error)" "$f" 2>/dev/null | cut -c1-400' || true
  exit 1
}
echo "PASS the hub's Sticks engine answers /health (set up automatically)"
echo "PASS Rakazo (Sticks engine) runs in the tenant image against the platform Postgres"

# The tenant enrols with the hub the production way: a one-time token from the hub, in the tenant's site config; the
# tenant's hub beat (every minute) enrols and then pulls its settings.
export PLATFORM_TEST_HUB_URL="http://127.0.0.1:${PULSAR_HUB_PORT:-8100}"
ENROL_TOKEN="$(python3 "$HERE/hub_api.py" token)"
compose exec -T -e ENROL_TOKEN="$ENROL_TOKEN" tenant python - <<'PY'
import json, os
path = "/srv/pulsar/sites/tenant1.localhost/site_config.json"
conf = json.load(open(path))
conf["hub_enrolment_token"] = os.environ["ENROL_TOKEN"]
json.dump(conf, open(path + ".tmp", "w"), indent=1)
os.replace(path + ".tmp", path)
PY
# The wallet must be on, or the reused tests would pass against an unmetered Pulsar.
python3 - "$WORK/run/pulsar.sock" "$WORK/engine_secret" <<'PY'
import http.client, json, socket, sys
class C(http.client.HTTPConnection):
    def connect(self):
        self.sock = socket.socket(socket.AF_UNIX); self.sock.settimeout(10); self.sock.connect(sys.argv[1])
c = C("localhost")
c.request("POST", "/credits/balance", "{}", {"Authorization": "Bearer " + open(sys.argv[2]).read().strip()})
b = json.loads(c.getresponse().read())
print("PASS credits wallet is on" if b.get("ok") else "FAIL credits wallet is off")
sys.exit(0 if b.get("ok") else 1)
PY
# Enrolled once the hub answers the tenant's packs call (over the hub's signed channel).
cat >"$WORK/packs_ready.py" <<'PY'
import http.client, json, socket, sys
class C(http.client.HTTPConnection):
    def connect(self):
        self.sock = socket.socket(socket.AF_UNIX); self.sock.settimeout(10); self.sock.connect(sys.argv[1])
c = C("localhost")
c.request("POST", "/credits/packs", "{}", {"Authorization": "Bearer " + open(sys.argv[2]).read().strip()})
sys.exit(0 if json.loads(c.getresponse().read()).get("packs") else 1)
PY
enrolled=""
for _ in $(seq 1 36); do
  if python3 "$WORK/packs_ready.py" "$WORK/run/pulsar.sock" "$WORK/engine_secret"; then
    enrolled=1
    break
  fi
  sleep 5
done
[ -n "$enrolled" ] || {
  echo "FAIL tenant did not enrol with the hub"
  exit 1
}
echo "PASS tenant enrolled with the hub (packs come from the hub)"
printf '#!/bin/sh\nexec python3 %s mark-paid "$1"\n' "$HERE/hub_api.py" >"$WORK/mark_paid"
chmod +x "$WORK/mark_paid"

export STICKS_E2E_PULSAR_SOCKET="$WORK/run/pulsar.sock"
STICKS_E2E_ENGINE_SECRET="$(cat "$WORK/engine_secret")"
export STICKS_E2E_ENGINE_SECRET
export STICKS_E2E_MARK_PAID="$WORK/mark_paid"
python "$STICKS_SERVER/scripts/build_engine.py" --workdir "$WORK/engine" --only e2e-steps
