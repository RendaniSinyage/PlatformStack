#!/bin/bash
echo "== containers"; docker ps -a --format '{{.Names}}|{{.Status}}' | sort
echo "== restarts"; for c in $(docker ps -q); do docker inspect -f '{{.Name}} {{.RestartCount}}' $c; done | awk '$2>0'
echo "== mail"; timeout 8 bash -c 'exec 3<>/dev/tcp/127.0.0.1/25; head -1 <&3'
echo "== certs"; for f in /etc/letsencrypt/live/*/cert.pem $(docker volume inspect -f '{{.Mountpoint}}' $(docker volume ls -q | grep -i cert) 2>/dev/null | sed 's|$|/live/*/cert.pem|'); do for g in $f; do [ -f "$g" ] && echo "$g $(openssl x509 -enddate -noout -in $g)"; done; done
echo "== disk"; df -h /
echo "== mem"; free -m; swapon --show
