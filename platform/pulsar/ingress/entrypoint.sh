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

# Master VPS ingress (platform/docker-compose.yml service ingress, container rokct-ingress). The one owner of 80/443.
# - /etc/nginx/conf.d is the host's: the server agent writes tenant and custom-domain vhosts there
#   (custom-<domain>.conf) and reloads with `docker exec rokct-ingress nginx -s reload`.
# - This script writes 00-hub.conf for SITE_NAME -> HUB_UPSTREAM: HTTP with the ACME webroot until the hub-cert
#   service has a certificate in /etc/letsencrypt/live/SITE_NAME, then HTTPS. It re-checks every 5 minutes and
#   reloads nginx when the file changed, so issued and renewed certificates are picked up.
set -eu
: "${SITE_NAME:?set SITE_NAME}"
UPSTREAM="${HUB_UPSTREAM:-http://app:8000}"
# The server's shared Sticks engine docker, public at https://SITE_NAME/sticks-engine/ for STICKS_ENGINE_URL.
ENGINE_UPSTREAM="${HUB_ENGINE_UPSTREAM:-http://sticks-engine:3100}"
WEBROOT="${ACME_WEBROOT:-/var/www/acme}"
CONF=/etc/nginx/conf.d/00-hub.conf
SITES_CONF=/etc/nginx/conf.d/10-sites.conf
ROUTES="${SITES_ROUTES:-/rokct/routes/routes.list}"
mkdir -p "$WEBROOT" /etc/nginx/conf.d

render() {
  live="/etc/letsencrypt/live/$SITE_NAME"
  # Docker DNS at request time (valid=1s: a 30s cache kept sending traffic to a restarted container's old IP
  # for ~20s after each deploy). A recreated app or engine container gets a new IP, and a name resolved once at
  # start would keep pointing at the old one (502 after each deploy).
  proxy="    resolver 127.0.0.11 valid=1s;
    set \$hub_up $UPSTREAM;
    set \$engine_up $ENGINE_UPSTREAM;
    location /sticks-engine/ {
        rewrite ^/sticks-engine/(.*)\$ /\$1 break;
        proxy_pass \$engine_up;
        proxy_set_header Host \$host;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection \"upgrade\";
        proxy_read_timeout 300s;
        client_max_body_size 50m;
    }
    location / {
        proxy_pass \$hub_up;
        proxy_set_header Host \$host;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        client_max_body_size 50m;
    }"
  acme="    location ^~ /.well-known/acme-challenge/ { root $WEBROOT; }"
  echo "# managed by rokct-ingress; do not edit"
  # unknown hosts get no site
  echo "server { listen 80 default_server; server_name _;
$acme
    location / { return 444; } }"
  if [ -f "$live/fullchain.pem" ] && [ -f "$live/privkey.pem" ]; then
    echo "server { listen 80; server_name $SITE_NAME;
$acme
    location / { return 301 https://\$host\$request_uri; } }"
    echo "server { listen 443 ssl; server_name $SITE_NAME;
    ssl_certificate $live/fullchain.pem;
    ssl_certificate_key $live/privkey.pem;
$proxy
}"
  else
    echo "server { listen 80; server_name $SITE_NAME;
$acme
$proxy
}"
  fi
}

# Next.js sites (platform/sites/routes/routes.list, "<domain> <upstream>" per line): same HTTP-then-HTTPS shape as the
# hub, certificates issued by hub-cert under /etc/letsencrypt/live/<domain>.
render_sites() {
  echo "# managed by rokct-ingress from sites/routes.list; do not edit"
  [ -f "$ROUTES" ] || return 0
  # Static sites: one copy per language under /srv/sites/<name>/<en|af>, picked by the rk-lang cookie.
  echo "map \$http_cookie \$site_lang { default en; \"~(^|;\\s*)rk-lang=af(;|\$)\" af; }"
  grep -v '^#' "$ROUTES" | while read -r dom up; do
    [ -n "$dom" ] && [ -n "$up" ] || continue
    live="/etc/letsencrypt/live/$dom"
    # Docker DNS at request time, so a stopped or missing site never stops nginx from starting.
    case "$up" in
    static:*)
      proxy="    root /srv/sites/${up#static:}/\$site_lang;
    location / { try_files \$uri \$uri/ \$uri/index.html =404; }
    error_page 404 /404.html;"
      ;;
    *)
      proxy="    resolver 127.0.0.11 valid=1s;
    set \$site_up $up;
    location / {
        proxy_pass \$site_up;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_buffering off;
    }"
      ;;
    esac
    acme="    location ^~ /.well-known/acme-challenge/ { root $WEBROOT; }"
    if [ -f "$live/fullchain.pem" ] && [ -f "$live/privkey.pem" ]; then
      echo "server { listen 80; server_name $dom;
$acme
    location / { return 301 https://\$host\$request_uri; } }"
      echo "server { listen 443 ssl; server_name $dom;
    ssl_certificate $live/fullchain.pem;
    ssl_certificate_key $live/privkey.pem;
$proxy
}"
    else
      echo "server { listen 80; server_name $dom;
$acme
$proxy
}"
    fi
  done
}

swap() {
  if cmp -s "$1.new" "$1"; then
    rm -f "$1.new"
    return 1
  fi
  mv "$1.new" "$1"
}

write() {
  changed=1
  render >"$CONF.new"
  swap "$CONF" && changed=0
  render_sites >"$SITES_CONF.new"
  swap "$SITES_CONF" && changed=0
  return $changed
}

rm -f /etc/nginx/conf.d/default.conf
write || true
(
  while sleep 300; do
    if write && nginx -t >/dev/null 2>&1; then nginx -s reload; fi
    # renewed certificates keep the same paths: reload every 12 hours regardless
    n=$((${n:-0} + 1))
    if [ "$n" -ge 144 ]; then
      n=0
      nginx -s reload
    fi
  done
) &
exec nginx -g 'daemon off;'
