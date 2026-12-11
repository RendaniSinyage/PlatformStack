#!/usr/bin/env bash
set +e
c=platform-hub-mail-1
sudo docker exec $c sh -c 'ls /etc/exim4; for f in /etc/aliases /etc/exim4/virtual/* /etc/exim4/passwd* /etc/exim4/*alias*; do [ -f "$f" ] && { echo "-- $f"; sed -E "s/:[^:]*\$/:<redacted>/" "$f" | grep -iE "juvo|^\*|@" | head -15; }; done; grep -n "tls_certificate\|tls_privatekey\|auth" /etc/exim4/exim4.conf.template 2>/dev/null | head'
echo "== mainlog juvo 7d"; sudo docker exec $c sh -c 'cat /var/log/exim4/mainlog* 2>/dev/null | grep -iE "juvo\.app" | tail -30'
echo "== auth fails"; sudo docker exec $c sh -c 'cat /var/log/exim4/mainlog* 2>/dev/null | grep -iE "authenticator failed|TLS error" | tail -10'
