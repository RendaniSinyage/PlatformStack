#!/bin/sh
# Copyright (c) 2026 ROKCT INTELLIGENCE (PTY) LTD
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU Affero General Public License as published
# by the Free Software Foundation, version 3.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
# GNU Affero General Public License for more details.
#
# You should have received a copy of the GNU Affero General Public License
# along with this program. If not, see <https://www.gnu.org/licenses/>.

# Entrypoint of the Pulsar-engine images (platform/pulsar/Dockerfile).
#   PULSAR_ROLE        hub | tenant (set by the image target)
#   PULSAR_SITE        a site to make on first start when it does not exist (the hub's control site; optional on a
#                      tenant docker, where the server agent's create_site adds sites)
#   PULSAR_SITE_EXTRA  JSON merged into that site's site_config.json when it is made (app_role, tenant_domain, ...)
#   PULSAR_CONF_<KEY>  written into PULSAR_SITE's site_config.json as <key> (lowercased) on every start; an empty
#                      value removes the key (payment gateway and OVH keys from production.env, set by deploy-master)
#   IGNITION_DB_HOST / IGNITION_DB_PORT / IGNITION_DB_ROOT_USER / IGNITION_DB_ROOT_PASSWORD   the Postgres superuser
#   STICKS_*           worked out by sticks_auto when the image carries the engine (STICKS_AUTO=0 turns that off);
#                      any value set here wins. The full list is in sticks-server docs/tasks/task-17-tenant-image.md
#   IGNITION_ADMIN_PASSWORD   the Administrator password of a site made here and of the API login
# serve: waits for Postgres, makes PULSAR_SITE if missing, then serves the site (IGNITION_SITE, else the only one;
# a tenant docker with no site yet waits until create_site makes one). worker | scheduler run the job processes.
# Anything else runs `python -m pulsar.ignition <args>`.
set -eu
umask 027
ROOT="${IGNITION_ROOT:-/srv/pulsar}"
mkdir -p "$ROOT/sites" "$ROOT/logs" "$ROOT/run"
[ -f "$ROOT/sites/common_site_config.json" ] || printf '{"db_type": "postgres"}\n' >"$ROOT/sites/common_site_config.json"
[ -f "$ROOT/sites/apps.txt" ] || : >"$ROOT/sites/apps.txt"
ign() { python -m pulsar.ignition --root "$ROOT" "$@"; }

wait_db() {
  python - <<'PY'
import os, sys, time
import psycopg
for _ in range(120):
    try:
        psycopg.connect(host=os.environ.get("IGNITION_DB_HOST", "127.0.0.1"), port=int(os.environ.get("IGNITION_DB_PORT", "5432")),
                        user=os.environ.get("IGNITION_DB_ROOT_USER", "postgres"),
                        password=os.environ.get("IGNITION_DB_ROOT_PASSWORD", ""), dbname="postgres", connect_timeout=3).close()
        sys.exit(0)
    except Exception:
        time.sleep(1)
sys.exit("pulsar: postgres did not answer")
PY
}

make_site() {
  site="$1"
  [ -f "$ROOT/sites/$site/site_config.json" ] && return 0
  persona=tenant
  [ "${PULSAR_ROLE:-tenant}" = hub ] && persona=control
  ign new-site "$site" --persona "$persona" --engine pulsar
  if [ -n "${PULSAR_SITE_EXTRA:-}" ]; then
    SITE_DIR="$ROOT/sites/$site" python - <<'PY'
import json, os
path = os.path.join(os.environ["SITE_DIR"], "site_config.json")
conf = json.load(open(path))
conf.update(json.loads(os.environ["PULSAR_SITE_EXTRA"]))
tmp = "%s.%d.tmp" % (path, os.getpid())  # serve, worker and scheduler start together
with open(tmp, "w") as fh:
    json.dump(conf, fh, indent=1)
os.replace(tmp, path)
PY
  fi
}

apply_conf_env() {
  site="$1"
  [ -f "$ROOT/sites/$site/site_config.json" ] || return 0
  env | grep -q '^PULSAR_CONF_' || return 0
  SITE_DIR="$ROOT/sites/$site" python - <<'PY'
import json, os
path = os.path.join(os.environ["SITE_DIR"], "site_config.json")
conf = json.load(open(path))
for k, v in os.environ.items():
    if k.startswith("PULSAR_CONF_") and len(k) > 12:
        key = k[12:].lower()
        if v.strip():
            conf[key] = v.strip()
        else:
            conf.pop(key, None)
tmp = "%s.%d.tmp" % (path, os.getpid())  # serve, worker and scheduler start together
with open(tmp, "w") as fh:
    json.dump(conf, fh, indent=1)
os.replace(tmp, path)
PY
}

first_site() {
  for d in "$ROOT"/sites/*/; do
    [ -f "${d}site_config.json" ] && grep -q '"pulsar_engine"' "${d}site_config.json" && {
      basename "$d"
      return 0
    }
  done
  return 1
}

# Sticks engine, set up automatically (Ray 2026-12-04: "configure both automatically"). On any image that carries
# the engine, serve fills in every STICKS_* setting it can work out and makes the engine's secrets once, kept on the
# data volume, so neither the hub nor a tenant docker needs a hand edit. Anything already set in the environment
# wins. STICKS_AUTO=0 turns this off.
sticks_auto() {
  [ "${STICKS_AUTO:-1}" = 0 ] && return 0
  [ -f "${STICKS_ENGINE:-/nonexistent}" ] || return 0
  site="${1:-}"
  [ -n "$site" ] || return 0
  sec="$ROOT/sticks/secrets"
  mkdir -p "$sec"
  for name in engine_secret content_key better_auth_secret supervisor_token screen_secret updater_token meeting_key; do
    [ -s "$sec/$name" ] || python -c 'import secrets; print(secrets.token_urlsafe(32))' >"$sec/$name"
  done
  # The engine logs in to the platform Postgres as the Pulsar superuser, in a database of its own per engine
  # (sticks_<tenant>), so the hub's engine and each tenant docker's never share or migrate the same one.
  : "${STICKS_TENANT:=${site%%.*}}"
  STICKS_DB_NAME="sticks_$(printf '%s' "$STICKS_TENANT" | tr -c 'A-Za-z0-9_' '_' | tr 'A-Z' 'a-z' | cut -c1-50)"
  export STICKS_DB_NAME
  [ -s "$sec/db_password" ] || printf '%s\n' "${IGNITION_DB_ROOT_PASSWORD:-}" >"$sec/db_password"
  python - <<'PY'
import os, psycopg
c = psycopg.connect(host=os.environ.get("IGNITION_DB_HOST", "127.0.0.1"), port=int(os.environ.get("IGNITION_DB_PORT", "5432")),
                    user=os.environ.get("IGNITION_DB_ROOT_USER", "postgres"), password=os.environ.get("IGNITION_DB_ROOT_PASSWORD", ""),
                    dbname="postgres", autocommit=True)
db = os.environ["STICKS_DB_NAME"]
if not c.execute("SELECT 1 FROM pg_database WHERE datname = %s", (db,)).fetchone():
    c.execute('CREATE DATABASE "%s"' % db)
# Roles are cluster-wide: two engines starting at once on one Postgres race on upstream's first migration
# (row_level_security creates rakazo_app), and the loser fails with a duplicate role. Make it here first, the same
# way that migration does, so the migration finds it.
try:
    if not c.execute("SELECT 1 FROM pg_roles WHERE rolname = 'rakazo_app'").fetchone():
        c.execute("CREATE ROLE rakazo_app NOLOGIN NOSUPERUSER NOBYPASSRLS NOCREATEDB NOCREATEROLE NOREPLICATION")
except (psycopg.errors.DuplicateObject, psycopg.errors.UniqueViolation):
    pass
c.close()
PY
  : "${STICKS_TENANT:=${site%%.*}}" "${STICKS_TENANT_SITE:=$site}"
  : "${STICKS_SECRETS_DIR:=$sec}" "${STICKS_ENGINE_SECRET_FILE:=$sec/engine_secret}"
  : "${STICKS_PULSAR_SOCKET:=$ROOT/run/pulsar.sock}"
  : "${STICKS_DATABASE_URL:=postgresql://${IGNITION_DB_ROOT_USER:-postgres}@${IGNITION_DB_HOST:-127.0.0.1}:${IGNITION_DB_PORT:-5432}/$STICKS_DB_NAME}"
  # The hub's engine must be reachable over https (onboarding plugin calls come back to it): ingress fronts it on the
  # hub's own domain and certificate at /sticks-engine/ (pulsar/ingress/entrypoint.sh), so no extra DNS or cert.
  # A tenant docker's engine is public the same way (Ray, 2026-12-06, option B): the server agent's vhost for each
  # tenant site forwards https://<site>/sticks-engine/ to this container's port 3100; a shared docker runs one engine
  # for all its sites, picked per request by X-Forwarded-Host and the sign-in token.
  # Upstream binds 127.0.0.1 by default; ingress reaches it over the docker network. Port 3100 is not published.
  : "${API_HOST:=0.0.0.0}"
  export API_HOST
  # The hub's own calls back to its engine need https (onboarding plugin calls); a tenant's stay inside the container.
  [ "${PULSAR_ROLE:-tenant}" = hub ] && : "${STICKS_ENGINE_URL:=https://$site/sticks-engine}"
  : "${STICKS_ENGINE_URL:=http://127.0.0.1:${API_PORT:-3100}}"
  : "${BETTER_AUTH_SECRET:=$(cat "$sec/better_auth_secret")}" "${SANDBOX_SUPERVISOR_TOKEN:=$(cat "$sec/supervisor_token")}"
  : "${SCREEN_PROXY_SECRET:=$(cat "$sec/screen_secret")}" "${RAKAZO_UPDATER_TOKEN:=$(cat "$sec/updater_token")}"
  : "${MEETING_SIGNING_KEY:=$(cat "$sec/meeting_key")}"
  export STICKS_TENANT STICKS_TENANT_SITE STICKS_SECRETS_DIR STICKS_ENGINE_SECRET_FILE STICKS_PULSAR_SOCKET \
    STICKS_DATABASE_URL STICKS_ENGINE_URL BETTER_AUTH_SECRET SANDBOX_SUPERVISOR_TOKEN SCREEN_PROXY_SECRET \
    RAKAZO_UPDATER_TOKEN MEETING_SIGNING_KEY
  # The hub's engine runs the onboarding Sticks (Ray 2026-12-04), answering through the hub itself.
  if [ "${PULSAR_ROLE:-tenant}" = hub ]; then
    : "${STICKS_HUB_ONBOARDING:=1}" "${STICKS_HUB_URL:=http://127.0.0.1:${PULSAR_PORT:-8000}}"
    export STICKS_HUB_ONBOARDING STICKS_HUB_URL
  fi
}

cmd="${1:-serve}"
case "$cmd" in
serve | worker | scheduler)
  shift || true
  wait_db
  [ -n "${PULSAR_SITE:-}" ] && make_site "$PULSAR_SITE" && apply_conf_env "$PULSAR_SITE"
  if [ -z "${IGNITION_SITE:-}" ]; then
    until site="$(first_site)"; do sleep 5; done
    # serve with no IGNITION_SITE serves every site by Host header (a shared tenant docker);
    # worker and scheduler run one site
    if [ "$cmd" != serve ]; then
      IGNITION_SITE="$site"
      export IGNITION_SITE
    fi
  fi
  if [ -z "${IGNITION_ADMIN_PASSWORD:-}" ] && [ -z "${IGNITION_API_TOKEN:-}" ]; then
    # a tenant docker that the server agent fills has no env login; serve still needs one, so it gets a
    # random token nobody knows (logins go through the site's stored users, set by new-site)
    IGNITION_API_TOKEN="$(python -c 'import secrets; print(secrets.token_urlsafe(32))')"
    export IGNITION_API_TOKEN
  fi
  # Sticks engine: set up automatically (sticks_auto above), then started next to serve when the image carries it.
  [ "$cmd" = serve ] && sticks_auto "${IGNITION_SITE:-${PULSAR_SITE:-${site:-}}}"
  if [ "$cmd" = serve ] && [ -n "${STICKS_TENANT:-}" ] && [ -f "${STICKS_ENGINE:-/nonexistent}" ]; then
    node "$STICKS_ENGINE" >>"$ROOT/logs/sticks-engine.log" 2>&1 &
  fi
  case "$cmd" in
  serve) exec python -m pulsar.ignition --root "$ROOT" serve --engine pulsar --host 0.0.0.0 --port "${PULSAR_PORT:-8000}" "$@" ;;
  *) exec python -m pulsar.ignition --root "$ROOT" "$cmd" --engine pulsar "$@" ;;
  esac
  ;;
*)
  exec python -m pulsar.ignition --root "$ROOT" "$@"
  ;;
esac
