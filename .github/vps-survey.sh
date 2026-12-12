#!/usr/bin/env bash
set +e
echo "== PS"; sudo docker ps --format '{{.Names}} | {{.Status}}'
echo "== FREE"; free -m; uptime
H=$(sudo docker ps --format '{{.Names}}' | grep -E 'hub' | grep -vE 'mail|db|redis' | head -3)
echo "HUBS: $H"
for c in $H; do echo "== ENV $c"; sudo docker exec $c sh -c 'env | grep -E "^(ADMIN_EMAIL|ADMIN_PASSWORD|PULSAR_ADMIN)" | sed -E "s/=(.).*/=\1***(set)/"'; done
for c in $H; do echo "== LOG $c"; sudo docker logs --since 40m $c 2>&1 | grep -iE "login|auth|401|403|429|admin" | grep -viE "password=|pwd=|token" | tail -30; done
echo "== MAILQ"; sudo docker exec platform-hub-mail-1 exim -bpc
sudo docker exec platform-hub-mail-1 sh -c 'tail -15 /var/log/exim4/mainlog' 2>&1 | cut -c1-200
