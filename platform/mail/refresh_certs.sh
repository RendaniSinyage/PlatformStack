#!/bin/bash
# Copyright (c) 2026 ROKCT INTELLIGENCE (PTY) LTD
# SPDX-License-Identifier: AGPL-3.0-only
#
# Copies renewed mail certificates into Exim's TLS folder while hub-mail keeps running. Deploys no longer
# restart hub-mail (a restart took mail down), so a certbot renewal reaches Exim here instead of at start.
# Exim reads the files per connection, so no reload is needed. Only changed files are copied.
# LE (letsencrypt live dir) and TLS (exim tls dir) can be overridden for tests.
set -u
LE="${LE:-/etc/letsencrypt/live}"
TLS="${TLS:-/etc/exim4/tls}"
PRIMARY_HOSTNAME="${PRIMARY_HOSTNAME:-mail.juvo.app}"
EXIM_USER="${EXIM_USER:-Debian-exim}"

copy_pair() { # src_dir dest_dir -> copies fullchain/privkey when they differ; prints the host when it did
  local src=$1 dst=$2 f changed=0
  [ -f "$src/fullchain.pem" ] && [ -f "$src/privkey.pem" ] || return 0
  mkdir -p "$dst"
  for f in fullchain.pem privkey.pem; do
    if ! cmp -s "$src/$f" "$dst/$f"; then
      cp -L "$src/$f" "$dst/$f.new" && mv -f "$dst/$f.new" "$dst/$f" && changed=1
    fi
  done
  chgrp -R "$EXIM_USER" "$dst" 2>/dev/null || true
  chmod 750 "$dst"
  chmod 640 "$dst/fullchain.pem" "$dst/privkey.pem"
  [ "$changed" = 1 ] && echo "refreshed $(basename "$src")"
  return 0
}

[ -d "$TLS" ] || exit 0
copy_pair "$LE/$PRIMARY_HOSTNAME" "$TLS"
chmod 644 "$TLS/fullchain.pem" 2>/dev/null || true
for d in "$LE"/mail.*; do
  [ -d "$d" ] || continue
  h=$(basename "$d")
  [ "$h" = "$PRIMARY_HOSTNAME" ] && continue
  copy_pair "$d" "$TLS/sni/$h"
done
