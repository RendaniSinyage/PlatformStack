#!/bin/bash
echo "== host exim fetola (all logs)"
sudo zgrep -h -i fetola /var/log/exim4/mainlog* 2>/dev/null | awk '{print $1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20}' | sort | tail -80
echo "== host exim rejects since 20 Nov mentioning juvo"
sudo zgrep -h -E 'rejected|\*\*|==' /var/log/exim4/mainlog* 2>/dev/null | grep -i 'hello@juvo' | sort | tail -30
echo "== hub-mail fetola"
for c in $(docker ps -a --format '{{.Names}}' | grep -i mail); do echo "-- $c"; docker logs --since 400h $c 2>&1 | grep -i fetola | tail -40; done
echo "== hub-mail hello@juvo last"
for c in $(docker ps -a --format '{{.Names}}' | grep -i mail); do docker logs --since 400h $c 2>&1 | grep -i 'hello@juvo' | tail -15; done
