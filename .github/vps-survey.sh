#!/bin/bash
echo "== containers"; docker ps -a --format '{{.Names}}|{{.Status}}' | sort
echo "== restarts"; for c in $(docker ps -q); do docker inspect -f '{{.Name}} {{.RestartCount}}' $c; done | awk '$2>0'
echo "== mail"; timeout 8 bash -c 'exec 3<>/dev/tcp/127.0.0.1/25; head -1 <&3'
echo "== certs"; for f in /etc/letsencrypt/live/*/cert.pem $(docker volume inspect -f '{{.Mountpoint}}' $(docker volume ls -q | grep -i cert) 2>/dev/null | sed 's|$|/live/*/cert.pem|'); do for g in $f; do [ -f "$g" ] && echo "$g $(openssl x509 -enddate -noout -in $g)"; done; done
echo "== disk"; df -h /
echo "== mem"; free -m; swapon --show
echo "== container log errors (24h)"; for c in $(docker ps --format '{{.Names}}'); do n=$(docker logs --since 24h $c 2>&1 | grep -ciE 'error|traceback|exception'); [ "$n" -gt 0 ] && echo "$c $n | last: $(docker logs --since 24h $c 2>&1 | grep -iE 'error|traceback|exception' | tail -1 | cut -c1-160)"; done
echo "== error log tables"; DB=$(docker ps --format '{{.Names}}' | grep -iE 'rpanel-db|hub.*db' | head -1); echo db=$DB
docker exec $DB sh -c 'for d in $(psql -U postgres -Atc "select datname from pg_database where not datistemplate"); do psql -U postgres -d $d -Atc "select current_database(), table_name from information_schema.tables where table_name ilike '"'"'%error%log%'"'"'" ; done' 2>&1 | head
