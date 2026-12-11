#!/usr/bin/env bash
set +e
c=platform-hub-mail-1
echo "== dkim files"; sudo docker exec $c sh -c 'ls -la /etc/exim4/dkim /etc/exim4/dkim_keys 2>&1; grep -rhn "dkim" /etc/exim4/conf.d/transport/* /etc/exim4/conf.d/main/* 2>/dev/null | grep -v "^#" | head -15'
echo "== dkim pubkeys"; sudo docker exec $c sh -c 'for k in /etc/exim4/dkim/*.pem /etc/exim4/dkim_keys/*; do [ -f "$k" ] && echo "$k" && openssl rsa -in "$k" -pubout 2>/dev/null | grep -v -- "-----" | tr -d "\n" | cut -c1-60 && echo; done'
echo "== recent outgoing DKIM"; sudo docker exec $c sh -c 'grep -h "DKIM" /var/log/exim4/mainlog | tail -5'
echo "== env names with CLOUDFLARE/CF_"; grep -rhoE "^(CLOUDFLARE|CF)_[A-Z_]*" /home/ubuntu/*/.env /home/ubuntu/*/*.env 2>/dev/null | sort -u
echo "== ingress"; sudo docker exec rokct-ingress sh -c 'nginx -v 2>&1; grep -rn "server_tokens\|add_header\|proxy_hide_header" /etc/nginx | head -20; ls /etc/nginx/conf.d | head'
