#!/bin/sh
# Copyright (c) 2026 ROKCT. Licensed under the GNU Affero General Public License v3 or later.
#
# Entrypoint of the shared Sticks engine docker (Dockerfile target sticks-engine-docker), one per server
# (Ray 2026-12-07: "Let platformstack now build sticks docker separately"). It serves every tenant on the server as
# its own organization (sticks-server docs/tasks/many-tenants.md), so STICKS_TENANT is NOT set here: tenants register
# through POST /internal/tenants and are told apart by the signing site of their sign-in token.
# Settings (any value set in the environment wins):
#   STICKS_DB_HOST/PORT/USER/PASSWORD  the platform Postgres (defaults: postgres:5432, user postgres)
#   STICKS_DB_NAME                      default sticks_shared (one database for the whole server's engine)
#   STICKS_ENGINE_URL                   default http://sticks-engine:3100 (how Pulsar dockers reach it)
# Secrets are made once and kept on the volume at /data/secrets.
set -eu
# Stick computers (sticks-server brief task 15/16). Started as root: the sandbox helper runs as root and gives each
# Stick its own uid (sticks-server sandbox/uids.ts, range 200000-299999), so one Stick's commands cannot read another
# Stick's folder, signal the helper, or replace its socket. /run/sticks and /data/home are root-owned and not writable
# by any Stick uid. Without the helper bundle (an older engine pin) the engine starts as before, with no computers.
if [ "$(id -u)" = 0 ]; then
  data="${STICKS_DATA:-/data}"
  helper="$(dirname "${STICKS_ENGINE:-/nonexistent}")/sticks-sandbox.mjs"
  mkdir -p "$data/secrets" "$data/home/sticks" /run/sticks
  # The secrets folder: the engine (node) owns it; the hub's pulsar user (gid HUB_GID, 999) may read engine_secret
  # only (the hub mounts this volume read-only to link itself). No Stick uid gets anything here.
  chown node:"${HUB_GID:-999}" "$data/secrets" && chown node:node "$data" && chmod 755 "$data" && chmod 2750 "$data/secrets"
  # setgid on the folder: files made in it get the hub's group; fix a secret made before this rule.
  if [ -f "$data/secrets/engine_secret" ]; then chgrp "${HUB_GID:-999}" "$data/secrets/engine_secret"; fi
  chown root:root "$data/home" "$data/home/sticks" /run/sticks && chmod 755 "$data/home" /run/sticks && chmod 711 "$data/home/sticks"
  if [ -f "$helper" ]; then
    # Stick job microVMs (Ray 2026-12-12; sticks-server sandbox/microvm.ts): with /dev/kvm passed in and the VM files in
    # the image, every Stick command runs in its own throwaway Firecracker VM (no network, no secrets, capped CPU/RAM/
    # disk). Firecracker runs as sticksvm (uid 199999, group kvm), never as root or a Stick uid. Without KVM the helper
    # keeps today's per-uid sandbox and says so.
    vm_env=""
    if [ -c /dev/kvm ] && [ -x /opt/sticks-vm/firecracker ] && [ "${STICKS_VM:-firecracker}" = firecracker ]; then
      chgrp kvm /dev/kvm && chmod 660 /dev/kvm
      mkdir -p /run/sticks/vm && chown root:root /run/sticks/vm && chmod 711 /run/sticks/vm
      vm_env="STICKS_VM=firecracker STICKS_VM_UID=199999 STICKS_VM_FIRECRACKER=/opt/sticks-vm/firecracker STICKS_VM_KERNEL=/opt/sticks-vm/vmlinux STICKS_VM_ROOTFS=/opt/sticks-vm/rootfs.ext4 STICKS_VM_WORK=/run/sticks/vm STICKS_VM_MAX=${STICKS_VM_MAX:-6}"
      echo "Stick jobs run in Firecracker microVMs" >&2
    else
      echo "no /dev/kvm or no VM files: Stick jobs run in the per-uid sandbox" >&2
    fi
    # shellcheck disable=SC2086
    env -i PATH=/usr/local/bin:/usr/bin:/bin SANDBOX_HOME_ROOT="$data/home/sticks" SANDBOX_SOCKET=/run/sticks/sandbox.sock $vm_env \
      node "$helper" &
    i=0
    while [ ! -S /run/sticks/sandbox.sock ] && [ "$i" -lt 200 ]; do
      sleep 0.2
      i=$((i + 1))
    done
    if [ -S /run/sticks/sandbox.sock ]; then
      chown node:node /run/sticks/sandbox.sock
      export STICKS_COMPUTER=helper STICKS_SANDBOX_SOCKET=/run/sticks/sandbox.sock
      # A Stick's commands must not reach the server's private networks (the Postgres address, other containers,
      # the metadata address). Rules for the Stick uid range; needs NET_ADMIN (docker-compose.sticks-engine.yml). A
      # failure is reported, not fatal: sandbox-selftest checks the result.
      for net in 10.0.0.0/8 172.16.0.0/12 192.168.0.0/16 169.254.0.0/16; do
        if ! iptables -C OUTPUT -m owner --uid-owner 200000-299999 -d "$net" -j REJECT 2>/dev/null; then
          iptables -A OUTPUT -m owner --uid-owner 200000-299999 -d "$net" -j REJECT 2>/dev/null ||
            {
              echo "could not install the Stick network rules (needs NET_ADMIN and iptables): private networks are reachable from Stick commands" >&2
              break
            }
        fi
      done
    else
      echo "sandbox helper did not start: Sticks have no computers" >&2
    fi
  else
    echo "no sandbox helper in this engine build ($helper): Sticks have no computers" >&2
  fi
  exec setpriv --reuid=node --regid=node --init-groups "$0" "$@"
fi
DATA="${STICKS_DATA:-/data}"
sec="$DATA/secrets"
mkdir -p "$sec"
for name in engine_secret content_key better_auth_secret supervisor_token screen_secret updater_token meeting_key; do
  [ -s "$sec/$name" ] || node -e 'process.stdout.write(require("crypto").randomBytes(32).toString("base64url")+"\n")' >"$sec/$name"
done
# Only engine_secret is for the hub (group read); every other secret is the engine's alone.
find "$sec" -maxdepth 1 -type f ! -name engine_secret -exec chmod 600 {} +
chmod 640 "$sec/engine_secret"
: "${STICKS_DB_HOST:=postgres}" "${STICKS_DB_PORT:=5432}" "${STICKS_DB_USER:=postgres}" "${STICKS_DB_NAME:=sticks_shared}"
: "${STICKS_DB_PASSWORD:?set STICKS_DB_PASSWORD (the platform Postgres password)}"
# The engine reads the database password from the secrets folder (sticks-server readSecret("db_password")).
(umask 077 && printf '%s\n' "$STICKS_DB_PASSWORD" >"$sec/db_password")
# The model gateway key (docker-compose.sticks-engine.yml model-gateway checks it); the engine reads secrets/gateway_key.
if [ -n "${STICKS_GATEWAY_KEY:-}" ]; then (umask 077 && printf '%s\n' "$STICKS_GATEWAY_KEY" >"$sec/gateway_key"); fi
unset STICKS_GATEWAY_KEY
# The Sticks GitHub App (sticks-server docs/github-app.md), from sticks-engine.env if set (Ray 2026-12-08: "put in
# env"). The engine reads them as files; the private key comes base64 on one line (base64 -w0 key.pem).
for pair in GITHUB_APP_ID:github_app_id GITHUB_APP_SLUG:github_app_slug GITHUB_APP_CLIENT_ID:github_app_client_id \
  GITHUB_APP_CLIENT_SECRET:github_app_client_secret; do
  var="${pair%%:*}"
  file="${pair#*:}"
  val="$(printenv "$var" || true)"
  if [ -n "$val" ]; then (umask 077 && printf '%s\n' "$val" >"$sec/$file"); fi
  unset "$var"
done
if [ -n "${GITHUB_APP_PRIVATE_KEY_B64:-}" ]; then (umask 077 && printf '%s' "$GITHUB_APP_PRIVATE_KEY_B64" | base64 -d >"$sec/github_app_private_key"); fi
unset GITHUB_APP_PRIVATE_KEY_B64
export PGPASSWORD="$STICKS_DB_PASSWORD"
until pg_isready -q -h "$STICKS_DB_HOST" -p "$STICKS_DB_PORT" -U "$STICKS_DB_USER"; do sleep 2; done
q() { psql -qAt -h "$STICKS_DB_HOST" -p "$STICKS_DB_PORT" -U "$STICKS_DB_USER" -d postgres -c "$1"; }
[ "$(q "SELECT 1 FROM pg_database WHERE datname = '$STICKS_DB_NAME'")" = 1 ] || q "CREATE DATABASE \"$STICKS_DB_NAME\""
# Same race guard as the Pulsar entrypoint: upstream's first migration creates this cluster-wide role.
[ "$(q "SELECT 1 FROM pg_roles WHERE rolname = 'rakazo_app'")" = 1 ] ||
  q "CREATE ROLE rakazo_app NOLOGIN NOSUPERUSER NOBYPASSRLS NOCREATEDB NOCREATEROLE NOREPLICATION" || true
unset PGPASSWORD
: "${STICKS_DATABASE_URL:=postgresql://$STICKS_DB_USER@$STICKS_DB_HOST:$STICKS_DB_PORT/$STICKS_DB_NAME}"
: "${API_HOST:=0.0.0.0}" "${API_PORT:=3100}"
# One engine for every tenant on the server: credits, memory and Pulsar calls go to each tenant's own docker
# (sticks-server pulsar-link.ts), on that docker's web port.
: "${STICKS_SHARED_ENGINE:=1}" "${STICKS_PULSAR_WEB_PORT:=8000}"
: "${STICKS_ENGINE_URL:=http://sticks-engine:$API_PORT}"
: "${STICKS_SECRETS_DIR:=$sec}" "${STICKS_ENGINE_SECRET_FILE:=$sec/engine_secret}"
: "${BETTER_AUTH_SECRET:=$(cat "$sec/better_auth_secret")}" "${SANDBOX_SUPERVISOR_TOKEN:=$(cat "$sec/supervisor_token")}"
: "${SCREEN_PROXY_SECRET:=$(cat "$sec/screen_secret")}" "${RAKAZO_UPDATER_TOKEN:=$(cat "$sec/updater_token")}"
: "${MEETING_SIGNING_KEY:=$(cat "$sec/meeting_key")}"
export STICKS_SHARED_ENGINE STICKS_PULSAR_WEB_PORT STICKS_DATABASE_URL API_HOST API_PORT STICKS_ENGINE_URL STICKS_SECRETS_DIR STICKS_ENGINE_SECRET_FILE \
  BETTER_AUTH_SECRET SANDBOX_SUPERVISOR_TOKEN SCREEN_PROXY_SECRET RAKAZO_UPDATER_TOKEN MEETING_SIGNING_KEY
[ -f "${STICKS_ENGINE:-/nonexistent}" ] || {
  echo "no Sticks engine in this image ($STICKS_ENGINE)" >&2
  exit 1
}
exec node "$STICKS_ENGINE"
