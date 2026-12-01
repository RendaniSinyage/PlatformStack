#!/usr/bin/env bash
# Platform test: each app is tested in its own repo against stand-ins; here the same tests run with the stand-ins
# dropped, against platformstack's built images (custom Postgres, Pulsar hub, Pulsar tenant).
#   run_platform_test.sh <sticks-server checkout>
#   PULSAR_DB_IMAGE / PULSAR_HUB_IMAGE / PULSAR_TENANT_IMAGE   the images to test (default the :local builds)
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
export PULSAR_DB_ROOT_PASSWORD="$(rand)" PULSAR_HUB_ADMIN_PASSWORD="$(rand)" PULSAR_TENANT_ADMIN_PASSWORD="$(rand)"
compose() { docker compose -p platform-test -f "$PLATFORM/docker-compose.pulsar.yml" -f "$HERE/docker-compose.platform-test.yml" "$@"; }
cleanup() {
  compose down -v --remove-orphans >/dev/null 2>&1 || true
  rm -rf "$WORK" 2>/dev/null || sudo rm -rf "$WORK" 2>/dev/null || true
}
trap cleanup EXIT

compose up -d postgres hub tenant >/dev/null
health() { docker inspect -f '{{.State.Health.Status}}' "$(compose ps -q tenant)"; }
for _ in $(seq 1 60); do
  [ "$(health)" = healthy ] && [ -S "$WORK/run/pulsar.sock" ] && break
  sleep 5
done
if [ "$(health)" != healthy ] || [ ! -S "$WORK/run/pulsar.sock" ]; then
  echo "FAIL tenant not healthy or engine socket not served"
  compose ps --format '{{.Service}} {{.State}} {{.Status}}'
  exit 1
fi
# The socket is 0660 for the pulsar user in the container; the runner's tests are another user.
compose exec -T -u root tenant chmod 0666 /srv/pulsar/run/pulsar.sock
echo "PASS stack is up (platform postgres, hub, tenant with the engine socket)"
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

STICKS_E2E_PULSAR_SOCKET="$WORK/run/pulsar.sock" STICKS_E2E_ENGINE_SECRET="$(cat "$WORK/engine_secret")" \
  python "$STICKS_SERVER/scripts/build_engine.py" --workdir "$WORK/engine" --only e2e-steps
